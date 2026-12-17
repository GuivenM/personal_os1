import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/utils/calendar_rows.dart';

void main() {
  CalendarEventData ev(String title, DateTime start, DateTime end, {String? description, bool allDay = false}) =>
      CalendarEventData(title: title, start: start, end: end, description: description, allDay: allDay);

  // 2026-12-14 is a Monday.
  final mon = DateTime(2026, 12, 14);

  test('maps a timed event to its weekday, start and end', () {
    final r = calendarEventsToRows([
      ev('Sport', DateTime(2026, 12, 16, 6, 30), DateTime(2026, 12, 16, 7, 15), description: 'Run\n5 km'),
    ]);
    expect(r.rows, [
      ['Wed', '06:30', '07:15', 'Sport', 'Run 5 km'],
    ]);
    expect(r.skipped, 0);
  });

  test('skips all-day, overnight and empty-title events and counts them', () {
    final r = calendarEventsToRows([
      ev('Holiday', mon, mon.add(const Duration(days: 1)), allDay: true),
      ev('Night shift', DateTime(2026, 12, 14, 22), DateTime(2026, 12, 15, 6)),
      ev('  ', DateTime(2026, 12, 14, 9), DateTime(2026, 12, 14, 10)),
      ev('Work', DateTime(2026, 12, 14, 9), DateTime(2026, 12, 14, 12)),
    ]);
    expect(r.rows.length, 1);
    expect(r.skipped, 3);
  });

  test('an event ending exactly at midnight ends at 23:59', () {
    final r = calendarEventsToRows([
      ev('Evening', DateTime(2026, 12, 14, 21), DateTime(2026, 12, 15)),
    ]);
    expect(r.rows.single[2], '23:59');
  });

  test('sorts by day then time and drops exact duplicates', () {
    final r = calendarEventsToRows([
      ev('B', DateTime(2026, 12, 15, 9), DateTime(2026, 12, 15, 10)),
      ev('A', DateTime(2026, 12, 14, 14), DateTime(2026, 12, 14, 15)),
      ev('A', DateTime(2026, 12, 14, 8), DateTime(2026, 12, 14, 9)),
      ev('a', DateTime(2026, 12, 14, 8), DateTime(2026, 12, 14, 9)),
    ]);
    expect(r.rows.map((x) => '${x[0]} ${x[1]} ${x[3]}').toList(), ['Mon 08:00 A', 'Mon 14:00 A', 'Tue 09:00 B']);
  });

  test('tsv has the header the import expects', () {
    final r = calendarEventsToRows([ev('X', DateTime(2026, 12, 14, 9), DateTime(2026, 12, 14, 10))]);
    expect(r.tsv.split('\n').first, 'Day\tStart\tEnd\tName\tDescription');
  });
}
