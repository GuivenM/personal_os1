import '../utils/json_parsing.dart';

double? _asDoubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

Map<String, dynamic> _map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
const _weekdayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// English month name of a `YYYY-MM` key (translated at display time).
String monthNameOf(String month) {
  final m = int.tryParse(month.length >= 7 ? month.substring(5, 7) : '') ?? 1;
  return _monthNames[(m - 1).clamp(0, 11)];
}

String yearOf(String month) => month.length >= 4 ? month.substring(0, 4) : '';

/// English weekday name for 0 = Monday.
String weekdayNameOf(int dow) => _weekdayNames[dow.clamp(0, 6)];

String monthKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

/// One month that has data (GET /recap/months).
class RecapMonth {
  const RecapMonth({required this.month, required this.doneBlocks, required this.completed});

  final String month;
  final int doneBlocks;

  /// False for the current month (preview only).
  final bool completed;

  factory RecapMonth.fromJson(Map<String, dynamic> json) => RecapMonth(
        month: json['month'] as String? ?? '',
        doneBlocks: asInt(json['done_blocks']),
        completed: json['completed'] as bool? ?? false,
      );
}

class RecapBook {
  const RecapBook({required this.title, required this.author});

  final String title;
  final String author;
}

/// The numbers behind the recap cards (GET /recap?month=YYYY-MM).
class MonthRecap {
  const MonthRecap({
    required this.month,
    required this.partial,
    required this.hasData,
    required this.blocksDone,
    required this.blocksTotal,
    required this.blocksRate,
    required this.perfectDays,
    required this.prevDone,
    required this.bestStreak,
    required this.bestWeekday,
    required this.bestWeekdayRate,
    required this.worstWeekday,
    required this.worstWeekdayRate,
    required this.finishedBooks,
    required this.quitCleanDays,
    required this.quitCravingsHeld,
    required this.quitSlips,
    required this.journalEntries,
    required this.learningMinutes,
    required this.musicMinutes,
    required this.spiritualDays,
    required this.healthDays,
    required this.ai,
  });

  final String month;

  /// The month isn't over: a preview without the AI note.
  final bool partial;
  final bool hasData;

  final int blocksDone;
  final int blocksTotal;
  final double? blocksRate;
  final int perfectDays;
  final int prevDone;
  final int bestStreak;

  final int? bestWeekday; // 0 = Monday
  final double? bestWeekdayRate;
  final int? worstWeekday;
  final double? worstWeekdayRate;

  final List<RecapBook> finishedBooks;

  /// null = the user has no quit tracker.
  final int? quitCleanDays;
  final int quitCravingsHeld;
  final int quitSlips;

  final int journalEntries;
  final int learningMinutes;
  final int musicMinutes;
  final int spiritualDays;
  final int healthDays;

  /// Short closing note written by the AI (finished months only).
  final String? ai;

  factory MonthRecap.fromJson(Map<String, dynamic> json) {
    final blocks = _map(json['blocks']);
    final weekdays = _map(json['weekdays']);
    final best = _map(weekdays['best']);
    final worst = _map(weekdays['worst']);
    final quit = json['quit'] is Map ? _map(json['quit']) : null;
    final health = _map(json['health']);
    final ai = (json['ai'] as String?)?.trim();

    return MonthRecap(
      month: json['month'] as String? ?? '',
      partial: json['partial'] as bool? ?? false,
      hasData: json['has_data'] as bool? ?? false,
      blocksDone: asInt(blocks['done']),
      blocksTotal: asInt(blocks['total']),
      blocksRate: _asDoubleOrNull(blocks['rate']),
      perfectDays: asInt(blocks['perfect_days']),
      prevDone: asInt(blocks['prev_done']),
      bestStreak: asInt(json['best_streak']),
      bestWeekday: best.isEmpty ? null : asInt(best['dow']),
      bestWeekdayRate: best.isEmpty ? null : _asDoubleOrNull(best['rate']),
      worstWeekday: worst.isEmpty ? null : asInt(worst['dow']),
      worstWeekdayRate: worst.isEmpty ? null : _asDoubleOrNull(worst['rate']),
      finishedBooks: [
        for (final b in (_map(json['books'])['finished'] as List<dynamic>? ?? const []))
          RecapBook(title: _map(b)['title'] as String? ?? '', author: _map(b)['author'] as String? ?? ''),
      ],
      quitCleanDays: quit == null ? null : asInt(quit['longest_clean_days']),
      quitCravingsHeld: quit == null ? 0 : asInt(quit['cravings_held']),
      quitSlips: quit == null ? 0 : asInt(quit['slips']),
      journalEntries: asInt(_map(json['journal'])['entries']),
      learningMinutes: asInt(json['learning_minutes']),
      musicMinutes: asInt(json['music_minutes']),
      spiritualDays: asInt(json['spiritual_days']),
      healthDays: asInt(health['days_logged']),
      ai: (ai == null || ai.isEmpty) ? null : ai,
    );
  }
}
