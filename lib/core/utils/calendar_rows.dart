/// What the schedule import needs from a calendar event. Kept free of any plugin
/// type so the conversion below can be unit-tested.
class CalendarEventData {
  const CalendarEventData({
    required this.title,
    required this.start,
    required this.end,
    this.description,
    this.allDay = false,
  });

  final String title;
  final String? description;

  /// Local time.
  final DateTime start;
  final DateTime end;
  final bool allDay;
}

/// Calendar events turned into import rows (Day, Start, End, Name, Description).
class CalendarRowsResult {
  const CalendarRowsResult({required this.rows, required this.skipped});

  final List<List<String>> rows;

  /// All-day events, events running past midnight, and unusable ones.
  final int skipped;

  /// Header + rows, tab-separated: the text the import sheet expects.
  String get tsv => [
        ['Day', 'Start', 'End', 'Name', 'Description'],
        ...rows,
      ].map((r) => r.join('\t')).join('\n');
}

const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _clean(String? text, int max) {
  final collapsed = (text ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  return collapsed.length > max ? collapsed.substring(0, max).trimRight() : collapsed;
}

String _hhmm(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

/// One week of events becomes the weekly schedule: each event lands on its
/// weekday. Timed events within a single day only; the rest are counted in
/// [CalendarRowsResult.skipped].
CalendarRowsResult calendarEventsToRows(Iterable<CalendarEventData> events) {
  final found = <({int day, int start, int end, String name, String description})>[];
  var skipped = 0;

  for (final e in events) {
    final name = _clean(e.title, 100);
    if (e.allDay || name.isEmpty) {
      skipped++;
      continue;
    }

    final startMin = e.start.hour * 60 + e.start.minute;
    var endMin = e.end.hour * 60 + e.end.minute;

    final sameDay = e.end.year == e.start.year && e.end.month == e.start.month && e.end.day == e.start.day;
    if (!sameDay) {
      // Ending exactly at midnight the next day is just "until the end of the day".
      final nextDay = DateTime(e.start.year, e.start.month, e.start.day + 1);
      final endsAtMidnight = e.end.year == nextDay.year &&
          e.end.month == nextDay.month &&
          e.end.day == nextDay.day &&
          endMin == 0;
      if (!endsAtMidnight) {
        skipped++;
        continue;
      }
      endMin = 24 * 60 - 1;
    }

    if (endMin <= startMin) {
      skipped++;
      continue;
    }

    found.add((
      day: e.start.weekday - 1,
      start: startMin,
      end: endMin,
      name: name,
      description: _clean(e.description, 300),
    ));
  }

  found.sort((a, b) {
    final byDay = a.day.compareTo(b.day);
    if (byDay != 0) return byDay;
    final byStart = a.start.compareTo(b.start);
    return byStart != 0 ? byStart : a.end.compareTo(b.end);
  });

  final rows = <List<String>>[];
  final seen = <String>{};
  for (final f in found) {
    final key = '${f.day}|${f.start}|${f.end}|${f.name.toLowerCase()}';
    if (!seen.add(key)) continue; // the same event copied on two calendars
    rows.add([_dayNames[f.day], _hhmm(f.start), _hhmm(f.end), f.name, f.description]);
  }

  return CalendarRowsResult(rows: rows, skipped: skipped);
}
