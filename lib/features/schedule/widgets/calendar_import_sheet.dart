import 'package:device_calendar_plus/device_calendar_plus.dart';
import 'package:flutter/material.dart' hide Text;

import '../../../core/i18n/i18n.dart';
import '../../../core/i18n/text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/calendar_rows.dart';

/// Lets the user pick calendars and a week from the calendar on this phone
/// (Google Calendar and any other account synced to it), and returns the
/// events as import rows. Returns null when dismissed.
Future<CalendarImportResult?> showCalendarImportSheet(BuildContext context) {
  return showModalBottomSheet<CalendarImportResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (context) => const _CalendarImportSheet(),
  );
}

/// The converted events, plus how many were read.
class CalendarImportResult {
  const CalendarImportResult({required this.rows, required this.read});

  final CalendarRowsResult rows;

  /// Events returned by the calendar before filtering.
  final int read;
}

class _CalendarImportSheet extends StatefulWidget {
  const _CalendarImportSheet();

  @override
  State<_CalendarImportSheet> createState() => _CalendarImportSheetState();
}

class _CalendarImportSheetState extends State<_CalendarImportSheet> {
  final _plugin = DeviceCalendar.instance;

  bool _loading = true;
  bool _denied = false;
  bool _busy = false;
  String? _error;
  List<Calendar> _calendars = const [];
  final Set<String> _selected = {};

  /// -1 last week, 0 this week, 1 next week.
  int _week = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      var status = await _plugin.hasPermissions();
      if (status != CalendarPermissionStatus.granted) {
        status = await _plugin.requestPermissions();
      }
      if (status != CalendarPermissionStatus.granted) {
        if (mounted) {
          setState(() {
            _denied = true;
            _loading = false;
          });
        }
        return;
      }

      final all = (await _plugin.listCalendars()).where((c) => !c.hidden).toList()
        ..sort((a, b) {
          if (a.isPrimary != b.isPrimary) return a.isPrimary ? -1 : 1;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });

      // Start with the calendars you can write to (your own); holidays and
      // subscribed feeds are usually read-only and stay unchecked.
      final own = all.where((c) => !c.readOnly).map((c) => c.id).toList();

      if (!mounted) return;
      setState(() {
        _calendars = all;
        _selected
          ..clear()
          ..addAll(own.isNotEmpty ? own : all.map((c) => c.id));
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = tr('Could not read your calendar.');
          _loading = false;
        });
      }
    }
  }

  Future<void> _read() async {
    if (_selected.isEmpty) {
      setState(() => _error = tr('Select at least one calendar.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final now = DateTime.now();
      final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1) + 7 * _week);
      final end = DateTime(monday.year, monday.month, monday.day + 7);

      final events = await _plugin.listEvents(monday, end, calendarIds: _selected.toList());
      final rows = calendarEventsToRows(
        events.map(
          (e) => CalendarEventData(
            title: e.title,
            description: e.description,
            start: e.startDate,
            end: e.endDate,
            allDay: e.isAllDay,
          ),
        ),
      );

      if (rows.rows.isEmpty) {
        if (mounted) {
          setState(() {
            _busy = false;
            _error = tr('No timed events found in this week.');
          });
        }
        return;
      }
      if (mounted) Navigator.of(context).pop(CalendarImportResult(rows: rows, read: events.length));
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = tr('Could not read your calendar.');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Import from calendar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
              'Reads the calendar on this phone (Google Calendar included, once your account is synced). '
              'One week of events becomes your weekly schedule. All-day events and events running past midnight are skipped.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator(color: AppColors.violet)),
              )
            else if (_denied) ...[
              const Text(
                'Calendar access is needed to read your events.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => _plugin.openAppSettings(),
                child: const Text('Open settings'),
              ),
            ] else if (_calendars.isEmpty) ...[
              Text(_error ?? 'No calendar found on this phone.', style: const TextStyle(color: AppColors.textSecondary)),
            ] else ...[
              const Text('Calendars', style: TextStyle(fontWeight: FontWeight.w600)),
              for (final c in _calendars)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _selected.contains(c.id),
                  title: Text(c.name),
                  subtitle: c.accountName == null ? null : Text(c.accountName!, style: const TextStyle(fontSize: 12)),
                  onChanged: _busy
                      ? null
                      : (value) => setState(() {
                            if (value == true) {
                              _selected.add(c.id);
                            } else {
                              _selected.remove(c.id);
                            }
                            _error = null;
                          }),
                ),
              const SizedBox(height: 12),
              const Text('Week', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: -1, label: Text('Last week')),
                  ButtonSegment(value: 0, label: Text('This week')),
                  ButtonSegment(value: 1, label: Text('Next week')),
                ],
                selected: {_week},
                onSelectionChanged: _busy ? null : (value) => setState(() => _week = value.first),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppColors.rouge, fontSize: 13)),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _busy ? null : _read,
                child: _busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                      )
                    : const Text('Use these events'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
