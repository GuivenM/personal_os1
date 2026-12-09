import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/offline/offline_providers.dart';
import '../../../core/offline/pending_update.dart';

import '../../../core/models/schedule_block_model.dart';
import '../../../core/models/schedule_model.dart';
import '../../../core/services/auth_service.dart';
import '../../dashboard/dashboard_screen.dart' show dashboardProvider;
import '../../stats/stats_screen.dart' show scheduleStatsProvider;

/// Today's blocks, with status-update logic per the spec:
/// - if a block has no `log_id` yet, the day hasn't been initialized —
///   call `POST /blocks` then reload to get canonical log_ids.
/// - otherwise just `PUT /blocks/{log_id}`.
///
/// Works offline: the last answer is cached, a day opened offline is built
/// from the saved week template, and a status change that can't reach the
/// server is queued on the phone and sent later (see offline_sync.dart).
class TodayScheduleNotifier extends StateNotifier<AsyncValue<ScheduleDayResponse>> {
  TodayScheduleNotifier(this._ref) : super(const AsyncValue.loading()) {
    load();
  }

  final Ref _ref;

  static const _dayCacheKey = 'schedule_day';
  static const _weekCacheKey = 'schedule_week';

  OfflineStatusNotifier get _offline => _ref.read(offlineStatusProvider.notifier);

  Future<void> load() async {
    state = const AsyncValue.loading();
    final storage = _ref.read(storageServiceProvider);
    try {
      // Send what was saved offline first, so the server's answer includes it.
      await _ref.read(offlineSyncProvider).flush();

      final api = _ref.read(scheduleApiProvider);
      final raw = await api.getScheduleRaw();
      await storage.writeCache(_dayCacheKey, jsonEncode(raw));

      final pending = await _ref.read(offlineSyncProvider).pending();
      state = AsyncValue.data(overlayPending(ScheduleDayResponse.fromJson(raw), pending));
      _offline.setOffline(false);
      _offline.refreshPending();
      _cacheWeek();
    } on ApiException catch (e, st) {
      if (e.isRetryable) {
        final saved = await _savedDay();
        if (saved != null) {
          state = AsyncValue.data(saved);
          _offline.setOffline(true);
          _offline.refreshPending();
          return;
        }
      }
      state = AsyncValue.error(e, st);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Today's blocks from what the phone saved: the cached day if it is today's,
  /// otherwise built from the saved week template, with offline changes on top.
  Future<ScheduleDayResponse?> _savedDay() async {
    final storage = _ref.read(storageServiceProvider);
    final now = DateTime.now();
    ScheduleDayResponse? day;

    try {
      final rawDay = await storage.readCache(_dayCacheKey);
      if (rawDay != null) {
        final cached = ScheduleDayResponse.fromJson(Map<String, dynamic>.from(jsonDecode(rawDay) as Map));
        if (cached.date == dateKey(now)) day = cached;
      }
    } catch (_) {}

    if (day == null) {
      try {
        final rawWeek = await storage.readCache(_weekCacheKey);
        if (rawWeek != null) {
          day = dayFromWeek(WeekScheduleResponse.fromJson(Map<String, dynamic>.from(jsonDecode(rawWeek) as Map)), now);
        }
      } catch (_) {}
    }

    if (day == null) return null;
    return markCurrent(overlayPending(day, await _ref.read(offlineSyncProvider).pending()), now);
  }

  /// Keeps the week template on the phone: it is the fallback for a day that
  /// is first opened offline.
  void _cacheWeek() {
    unawaited(() async {
      try {
        final raw = await _ref.read(scheduleApiProvider).getWeekRaw();
        await _ref.read(storageServiceProvider).writeCache(_weekCacheKey, jsonEncode(raw));
      } catch (_) {}
    }());
  }

  /// Mirrors a status change into the cached day, so a restart still shows it.
  Future<void> _patchCache(int blockId, int? logId, String status) async {
    try {
      final storage = _ref.read(storageServiceProvider);
      final rawDay = await storage.readCache(_dayCacheKey);
      if (rawDay == null) return;
      final map = Map<String, dynamic>.from(jsonDecode(rawDay) as Map);
      for (final b in (map['blocks'] as List<dynamic>? ?? const [])) {
        final block = b as Map<String, dynamic>;
        if (block['block_id'].toString() == blockId.toString()) {
          block['status'] = status;
          if (logId != null) block['log_id'] = logId;
        }
      }
      await storage.writeCache(_dayCacheKey, jsonEncode(map));
    } catch (_) {}
  }

  Future<void> setStatus(ScheduleBlock block, String status) async {
    final current = state.value;
    if (current == null) return;

    try {
      final api = _ref.read(scheduleApiProvider);
      var workingBlocks = current.blocks;
      int logId;

      if (block.logId == null) {
        await api.initDay(date: current.date);
        final refreshed = await api.getSchedule(date: current.date);
        workingBlocks = refreshed.blocks;
        final match = workingBlocks.where((b) => b.blockId == block.blockId).toList();
        if (match.isEmpty || match.first.logId == null) {
          throw StateError("Could not initialize today's blocks.");
        }
        logId = match.first.logId!;
      } else {
        logId = block.logId!;
      }

      await api.updateBlockStatus(logId: logId, status: status);

      final newBlocks = workingBlocks
          .map((b) => b.blockId == block.blockId ? b.copyWith(logId: logId, status: status) : b)
          .toList();

      state = AsyncValue.data(current.copyWith(blocks: newBlocks));
      _offline.setOffline(false);
      _patchCache(block.blockId, logId, status);

      // A block just got validated: refresh the dashboard so the streak is
      // re-read and a 7/28-day milestone can be celebrated right away.
      if (status == 'done') _ref.invalidate(dashboardProvider);
    } on ApiException catch (e) {
      if (!e.isRetryable) rethrow;
      await _saveOffline(current, block, status);
    }
  }

  /// No connection: keep the change on the phone, show it right away, and
  /// let [OfflineStatusNotifier.syncNow] send it when the network is back.
  Future<void> _saveOffline(ScheduleDayResponse current, ScheduleBlock block, String status) async {
    await _ref.read(offlineSyncProvider).enqueue(
          PendingBlockUpdate(
            date: current.date,
            blockId: block.blockId,
            status: status,
            queuedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );

    state = AsyncValue.data(
      current.copyWith(
        blocks: [for (final b in current.blocks) b.blockId == block.blockId ? b.copyWith(status: status) : b],
      ),
    );
    _patchCache(block.blockId, null, status);
    _offline.setOffline(true);
    _offline.refreshPending();
  }
}

final todayScheduleProvider =
    StateNotifierProvider.autoDispose<TodayScheduleNotifier, AsyncValue<ScheduleDayResponse>>((ref) {
  return TodayScheduleNotifier(ref);
});

/// Blocks of a past day, to check the ones that were forgotten (needs the
/// connection, unlike today's blocks). Same two-step logic as today: a block
/// with no `log_id` means the day was never initialized.
class PastDayNotifier extends StateNotifier<AsyncValue<ScheduleDayResponse>> {
  PastDayNotifier(this._ref, this.date) : super(const AsyncValue.loading()) {
    load();
  }

  final Ref _ref;
  final String date;

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(await _ref.read(scheduleApiProvider).getSchedule(date: date));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> setStatus(ScheduleBlock block, String status) async {
    final current = state.value;
    if (current == null) return;

    final api = _ref.read(scheduleApiProvider);
    var blocks = current.blocks;
    int logId;

    if (block.logId == null) {
      await api.initDay(date: date);
      blocks = (await api.getSchedule(date: date)).blocks;
      final match = blocks.where((b) => b.blockId == block.blockId).toList();
      if (match.isEmpty || match.first.logId == null) {
        throw StateError('Could not initialize this day.');
      }
      logId = match.first.logId!;
    } else {
      logId = block.logId!;
    }

    await api.updateBlockStatus(logId: logId, status: status);

    state = AsyncValue.data(
      current.copyWith(
        blocks: [for (final b in blocks) b.blockId == block.blockId ? b.copyWith(logId: logId, status: status) : b],
      ),
    );

    // Streak, heatmap, history and today's numbers all depend on past days.
    _ref.invalidate(dashboardProvider);
    _ref.invalidate(scheduleStatsProvider);
    _ref.invalidate(scheduleHistoryProvider);
  }
}

final pastDayScheduleProvider =
    StateNotifierProvider.autoDispose.family<PastDayNotifier, AsyncValue<ScheduleDayResponse>, String>((ref, date) {
  return PastDayNotifier(ref, date);
});

final weekScheduleProvider = FutureProvider.autoDispose<WeekScheduleResponse>((ref) async {
  final api = ref.watch(scheduleApiProvider);
  return api.getWeek();
});

final scheduleHistoryProvider = FutureProvider.autoDispose<ScheduleHistoryResponse>((ref) async {
  final api = ref.watch(scheduleApiProvider);
  return api.getHistory();
});
