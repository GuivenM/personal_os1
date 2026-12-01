import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../api/api_client.dart';
import '../api/quit_api.dart';
import '../api/schedule_api.dart';
import '../models/schedule_block_model.dart';
import '../models/quit_model.dart';
import '../models/schedule_model.dart';
import 'device_timezone.dart';
import 'storage_service.dart';
import 'streak_milestones.dart';
import '../i18n/i18n.dart';
import '../i18n/language_provider.dart';
import '../offline/offline_sync.dart';
import '../offline/pending_update.dart';

/// Runs when the user taps a notification or one of its action buttons.
///
/// Must be a top-level function annotated as an entry point: when the app
/// is closed, Android starts a headless Dart isolate just for this call.
/// That isolate has no Riverpod and no UI, so it builds its own API client
/// (token comes from secure storage, same as in the app).
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  _handleNotificationResponse(response);
}

const String _actionDone = 'done';

Future<void> _handleNotificationResponse(NotificationResponse response) async {
  if (response.actionId != _actionDone) return; // plain tap: just opens the app
  // This may run in a headless isolate: load the language the app is using.
  await loadResolvedLanguage(StorageService());
  final payload = response.payload;
  if (payload == null) return;

  // Payload format: "<blockId>|<dayOffset>|<blockName>". dayOffset is 1 when
  // the reminder fired the evening before a block that starts just after
  // midnight, so the block belongs to "tomorrow".
  final parts = payload.split('|');
  final blockId = int.tryParse(parts.first);
  if (blockId == null) return;
  final dayOffset = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
  final blockName = parts.length > 2 ? parts.sublist(2).join('|') : 'block';

  final storage = StorageService();
  final api = ScheduleApi(ApiClient(storageService: storage));
  final sync = OfflineSync(api, storage);
  final update = PendingBlockUpdate(
    date: _localDate(plusDays: dayOffset),
    blockId: blockId,
    status: 'done',
    queuedAt: DateTime.now().millisecondsSinceEpoch,
  );

  try {
    if (!await sync.push(update)) throw StateError('Block not found for ${update.date}');
  } on ApiException catch (e) {
    if (e.isRetryable) {
      // No connection: keep it on the phone, the app sends it as soon as it can.
      await sync.enqueue(update);
      await _showSavedOffline(blockName);
    } else {
      await _showDoneFailed(blockName);
    }
    return;
  } catch (_) {
    await _showDoneFailed(blockName);
    return;
  }

  // The block is validated. Separate try: a failure here (e.g. the history
  // call) must never be reported as "couldn't mark as done".
  try {
    final history = await api.getHistory();
    final milestone = await StreakMilestones.check(history.streak, storage);
    if (milestone != null) {
      // The app is closed: celebrate by notification now, and queue the
      // in-app celebration for the next time it opens.
      await storage.savePendingCelebration(milestone.streak);
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('ic_stat_notification')),
      );
      await _showStreakNotification(plugin, milestone);
    }
  } catch (_) {}
}

/// Congratulation notification: a normal one every 7 days, a bigger,
/// longer one (BigText, own louder channel) every 28.
Future<void> _showStreakNotification(FlutterLocalNotificationsPlugin plugin, StreakMilestone m) {
  return plugin.show(
    700000 + m.streak,
    tr(m.title),
    tr(m.message),
    NotificationDetails(
      android: AndroidNotificationDetails(
        m.big ? 'streak_big' : 'streak_milestones',
        m.big ? tr('Big streak milestones') : tr('Streak milestones'),
        channelDescription: m.big
            ? tr('A big celebration every 28 days of streak.')
            : tr('A congratulation every 7 days of streak.'),
        importance: m.big ? Importance.max : Importance.high,
        priority: m.big ? Priority.max : Priority.high,
        color: m.big ? const Color(0xFFF59E0B) : const Color(0xFF6C5CE7),
        styleInformation: BigTextStyleInformation(tr(m.message)),
      ),
      iOS: const DarwinNotificationDetails(),
    ),
  );
}

/// "Today" on the DEVICE's clock, which is what the user means by today.
/// Plain DateTime so the headless isolate doesn't need the timezone database.
String _localDate({int plusDays = 0}) {
  final now = DateTime.now();
  final d = DateTime(now.year, now.month, now.day + plusDays);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}

/// Tells the user the tap didn't register (offline, expired session...) so
/// they don't wrongly believe the block was validated.
/// The tap on Done happened without a connection: tell the user it is safe.
Future<void> _showSavedOffline(String blockName) async {
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    const InitializationSettings(android: AndroidInitializationSettings('ic_stat_notification')),
  );
  await plugin.show(
    888887,
    tr('Saved offline'),
    tr('"$blockName" will sync when you are back online.'),
    NotificationDetails(
      android: AndroidNotificationDetails(
        'block_reminders',
        tr('Block reminders'),
        importance: Importance.high,
        priority: Priority.high,
        color: const Color(0xFF6C5CE7),
      ),
    ),
  );
}

Future<void> _showDoneFailed(String blockName) async {
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    const InitializationSettings(android: AndroidInitializationSettings('ic_stat_notification')),
  );
  await plugin.show(
    888888,
    tr("Couldn't mark \"$blockName\" as done"),
    tr('Open the app to validate it manually.'),
    NotificationDetails(
      android: AndroidNotificationDetails(
        'block_reminders',
        tr('Block reminders'),
        importance: Importance.high,
        priority: Priority.high,
        color: const Color(0xFF6C5CE7),
      ),
    ),
  );
}

/// Schedules a local notification 5 minutes before each of today's blocks
/// (spec section 18): title = block name, body = `HH:MM – HH:MM`.
///
/// Notifications are cancelled and re-scheduled every time
/// [scheduleForBlocks] is called — on app launch and whenever a fresh
/// dashboard/schedule load happens — rather than via a true midnight
/// background trigger. A real midnight trigger needs a background-isolate
/// scheduler (e.g. `android_alarm_manager_plus` / `workmanager`), which is
/// a meaningfully bigger addition (extra native setup, a background entry
/// point, battery-optimization edge cases); happy to add it if this
/// "refresh on open" approximation isn't good enough in practice.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    tz_data.initializeTimeZones();
    // Reminders must follow the user's own clock (see device_timezone.dart);
    // UTC, the `timezone` package default, if nothing matches.
    try {
      final name = await deviceTimezone();
      if (name != null) tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {}

    // A dedicated flat white silhouette, not the full-color launcher
    // icon — Android composites status-bar/notification icons itself
    // (tinting them with the color below), and feeding it a multi-color
    // icon is what was causing the boxed 'card' fallback look instead of
    // a clean icon like other apps show.
    const androidSettings = AndroidInitializationSettings('ic_stat_notification');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: _handleNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    await _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    // Needed on Android 12+ for exact-time scheduling (block reminders
    // need to fire close to the actual minute, not "sometime in the next
    // 15 minutes"). No-op / auto-granted on older Android like this
    // device's.
    await android?.requestExactAlarmsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  /// Cancels every previously scheduled block reminder, then schedules a
  /// new one 5 minutes before each of [blocks]' start time — skipping any
  /// block whose reminder time has already passed today.
  Future<void> scheduleForBlocks(List<ScheduleBlock> blocks) async {
    if (!_initialized) await init();
    await _plugin.cancelAll();

    final now = tz.TZDateTime.now(tz.local);

    for (final block in blocks) {
      final start = _parseTime(block.timeStart);
      if (start == null) continue;

      final reminderTime = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        start.$1,
        start.$2,
      ).subtract(const Duration(minutes: 5));

      if (reminderTime.isBefore(now)) continue;

      final end = _parseTime(block.timeEnd) ?? start;

      await _plugin.zonedSchedule(
        block.blockId,
        block.name,
        '${_format(start)} – ${_format(end)}',
        reminderTime,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'block_reminders',
            tr('Block reminders'),
            channelDescription: tr('Reminds you 5 minutes before each scheduled block starts.'),
            importance: Importance.high,
            priority: Priority.high,
            color: const Color(0xFF6C5CE7),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  /// Fetches the 7-day template and schedules it as WEEKLY recurring
  /// reminders (see [scheduleForWeek]). Failures are swallowed on purpose:
  /// if the network is down, the reminders already registered with the OS
  /// keep firing, which is exactly what we want.
  Future<void> syncWeekReminders(ScheduleApi api) async {
    try {
      final week = await api.getWeek();
      await scheduleForWeek(week);
    } catch (_) {}
  }

  /// Registers one repeating notification per template block, 5 minutes
  /// before its start, repeating every week on the same weekday/time
  /// (`DateTimeComponents.dayOfWeekAndTime`).
  ///
  /// Because the OS owns these alarms, they keep firing whether or not the
  /// app is ever opened again, they survive reboots (the boot receiver in
  /// AndroidManifest.xml re-registers them), and they never "run out":
  /// opening the app is only needed when the template itself changes.
  Future<void> scheduleForWeek(WeekScheduleResponse week) async {
    if (!_initialized) await init();
    // Only clear the block reminders (ids below 700000) so the quit-tracker
    // milestones (ids from 800000) survive a weekly resync.
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (p.id < 700000) await _plugin.cancel(p.id);
    }

    final now = tz.TZDateTime.now(tz.local);

    for (final day in week.days) {
      // API: 0 = Monday ... 6 = Sunday. Dart: DateTime.monday == 1.
      final weekday = day.dayOfWeek + 1;

      for (final block in day.blocks) {
        final start = _parseTime(block.timeStart);
        if (start == null) continue;
        final end = _parseTime(block.timeEnd) ?? start;

        // Next occurrence of this weekday at the block's start time.
        var startAt = tz.TZDateTime(tz.local, now.year, now.month, now.day, start.$1, start.$2);
        while (startAt.weekday != weekday) {
          startAt = startAt.add(const Duration(days: 1));
        }
        // The reminder may land on the previous day for blocks starting
        // right after midnight; the weekly repeat follows the reminder
        // time's own weekday, so that still works.
        var reminderAt = startAt.subtract(const Duration(minutes: 5));
        while (!reminderAt.isAfter(now)) {
          reminderAt = reminderAt.add(const Duration(days: 7));
        }

        await _plugin.zonedSchedule(
          block.blockId,
          block.name,
          '${_format(start)} – ${_format(end)}',
          reminderAt,
          _blockDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          payload: '${block.blockId}|${reminderAt.weekday == weekday ? 0 : 1}|${block.name}',
        );
      }
    }
  }

  /// The "Done" button validates the block straight from the notification
  /// (see [notificationTapBackground]) without opening the app.
  // A getter, not a const: the texts depend on the language chosen at runtime.
  static NotificationDetails get _blockDetails => NotificationDetails(
    android: AndroidNotificationDetails(
      'block_reminders',
      tr('Block reminders'),
      channelDescription: tr('Reminds you 5 minutes before each scheduled block starts.'),
      importance: Importance.high,
      priority: Priority.high,
      color: const Color(0xFF6C5CE7),
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          _actionDone,
          tr('Done'),
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    ),
    iOS: const DarwinNotificationDetails(),
  );

  static const int _quitIdBase = 800000;

  /// Outside the block (< 700000) and quit (800000..888887) ranges, so neither
  /// resync cancels it.
  static const int _monthlyRecapId = 899001;

  /// On the 1st of every month at 9:00 (the phone's clock): "your recap is
  /// ready". The OS repeats it, so it fires even if the app is never opened.
  Future<void> scheduleMonthlyRecap() async {
    if (!_initialized) await init();
    final now = tz.TZDateTime.now(tz.local);
    var first = tz.TZDateTime(tz.local, now.year, now.month, 1, 9);
    if (!first.isAfter(now)) first = tz.TZDateTime(tz.local, now.year, now.month + 1, 1, 9);

    await _plugin.zonedSchedule(
      _monthlyRecapId,
      tr('Your monthly recap is ready'),
      tr('Look back on your last month.'),
      first,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'monthly_recap',
          tr('Monthly recap'),
          channelDescription: tr("Tells you when last month's recap is ready."),
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          color: const Color(0xFF6C5CE7),
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
    );
  }

  /// Fetches the quit trackers and schedules their milestone notifications.
  /// Errors are swallowed (older API, offline): existing alarms keep firing.
  Future<void> syncQuitReminders(QuitApi api) async {
    try {
      await scheduleQuitMilestones(await api.list());
    } catch (_) {}
  }

  /// One notification per FUTURE milestone of each active tracker, scheduled
  /// at the exact moment it is reached (quit time + N days). The OS owns the
  /// alarms, so they fire even if the app is never opened again.
  ///
  /// Wording is deliberately neutral (no tracker name, hidden content on the
  /// lock screen): this is sensitive information.
  Future<void> scheduleQuitMilestones(List<QuitTracker> trackers) async {
    if (!_initialized) await init();

    for (final p in await _plugin.pendingNotificationRequests()) {
      if (p.id >= _quitIdBase && p.id < 888888) await _plugin.cancel(p.id);
    }

    final now = tz.TZDateTime.now(tz.local);
    for (final t in trackers.where((t) => t.active)) {
      for (var i = 0; i < quitMilestones.length; i++) {
        final days = quitMilestones[i];
        final at = tz.TZDateTime.from(t.quitAt.add(Duration(days: days)), tz.local);
        if (!at.isAfter(now)) continue;

        await _plugin.zonedSchedule(
          _quitIdBase + t.id * 100 + i,
          tr('🏆 Milestone reached'),
          days == 1 ? tr('One full day. This is how it starts.') : tr('$days days. Keep going.'),
          at,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'quit_milestones',
              tr('Quit tracker milestones'),
              channelDescription: tr('Celebrates each milestone of your quit tracker, the moment it is reached.'),
              importance: Importance.high,
              priority: Priority.high,
              color: const Color(0xFFF59E0B),
              visibility: NotificationVisibility.private,
            ),
            iOS: const DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    }
  }

  /// Streak congratulation (every 7 days, big one every 28).
  Future<void> showStreakCongrats(StreakMilestone milestone) async {
    if (!_initialized) await init();
    await _showStreakNotification(_plugin, milestone);
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  /// Fires an immediate notification — useful to verify permissions and
  /// the notification channel are working without waiting for a real
  /// block reminder.
  Future<void> showTestNotification() async {
    if (!_initialized) await init();
    await _plugin.show(
      999999,
      tr('Test notification'),
      tr('If you can see this, notifications are working.'),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'block_reminders',
          tr('Block reminders'),
          channelDescription: tr('Reminds you 5 minutes before each scheduled block starts.'),
          importance: Importance.high,
          priority: Priority.high,
          color: const Color(0xFF6C5CE7),
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  /// Returns (hour, minute) parsed from a "HH:MM" or "HH:MM:SS" string.
  (int, int)? _parseTime(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return (h, m);
  }

  String _format((int, int) time) {
    return '${time.$1.toString().padLeft(2, '0')}:${time.$2.toString().padLeft(2, '0')}';
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService.instance;
});        
