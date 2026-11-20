import '../utils/json_parsing.dart';

double? _asDoubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

/// One calendar day of the heatmap: blocks planned and blocks done.
class StatsDay {
  const StatsDay({required this.date, required this.total, required this.done});

  final DateTime date;
  final int total;
  final int done;

  /// 0..1 share of planned blocks done (0 when nothing was planned).
  double get ratio => total == 0 ? 0 : (done / total).clamp(0.0, 1.0);

  bool get perfect => total > 0 && done >= total;

  factory StatsDay.fromJson(Map<String, dynamic> json) {
    return StatsDay(
      date: DateTime.parse(json['date'] as String),
      total: asInt(json['total']),
      done: asInt(json['done']),
    );
  }
}

class StatsSummary {
  const StatsSummary({
    required this.streak,
    required this.bestStreak,
    required this.doneBlocks,
    required this.perfectDays,
    required this.rate7,
    required this.rate30,
    required this.byWeekday,
  });

  final int streak;
  final int bestStreak;
  final int doneBlocks;
  final int perfectDays;

  /// Completion rate (0..1) over the last 7 / 30 days up to yesterday; null = nothing planned.
  final double? rate7;
  final double? rate30;

  /// Average completion per weekday, Monday first; null = no data for that day.
  final List<double?> byWeekday;

  factory StatsSummary.fromJson(Map<String, dynamic> json) {
    final weekday = (json['by_weekday'] as List<dynamic>? ?? const []).map(_asDoubleOrNull).toList();
    while (weekday.length < 7) {
      weekday.add(null);
    }
    return StatsSummary(
      streak: asInt(json['streak']),
      bestStreak: asInt(json['best_streak']),
      doneBlocks: asInt(json['done_blocks']),
      perfectDays: asInt(json['perfect_days']),
      rate7: _asDoubleOrNull(json['rate_7']),
      rate30: _asDoubleOrNull(json['rate_30']),
      byWeekday: weekday,
    );
  }
}

/// GET /schedule/stats — heatmap days (only from the user's first day on) + summary.
class ScheduleStats {
  const ScheduleStats({required this.from, required this.to, required this.days, required this.summary});

  /// Monday of the oldest displayed week.
  final DateTime from;
  final DateTime to;
  final List<StatsDay> days;
  final StatsSummary summary;

  factory ScheduleStats.fromJson(Map<String, dynamic> json) {
    return ScheduleStats(
      from: DateTime.parse(json['from'] as String),
      to: DateTime.parse(json['to'] as String),
      days: (json['days'] as List<dynamic>? ?? const [])
          .map((e) => StatsDay.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      summary: StatsSummary.fromJson(
        json['summary'] is Map ? Map<String, dynamic>.from(json['summary'] as Map) : const <String, dynamic>{},
      ),
    );
  }

  /// Number of week columns in the heatmap.
  int get weekCount {
    final lastDay = DateTime(to.year, to.month, to.day);
    final firstDay = DateTime(from.year, from.month, from.day);
    // Calendar-day difference (immune to DST hours).
    final days = DateTime.utc(lastDay.year, lastDay.month, lastDay.day)
        .difference(DateTime.utc(firstDay.year, firstDay.month, firstDay.day))
        .inDays;
    return days ~/ 7 + 1;
  }

  /// Calendar date of a heatmap cell (week 0 = oldest, weekday 0 = Monday).
  DateTime dateAt(int week, int weekday) => DateTime(from.year, from.month, from.day + week * 7 + weekday);

  /// The day to colour for a cell, or null when there is no data
  /// (before the user started, or in the future).
  StatsDay? dayAt(int week, int weekday) {
    final wanted = dateAt(week, weekday);
    for (final d in days) {
      if (d.date.year == wanted.year && d.date.month == wanted.month && d.date.day == wanted.day) return d;
    }
    return null;
  }
}
