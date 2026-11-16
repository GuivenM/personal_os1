import '../utils/json_parsing.dart';

/// Days at which a milestone is celebrated. Mirrors `QuitStats::MILESTONES`
/// in the API — keep both lists identical.
const List<int> quitMilestones = [1, 3, 7, 14, 30, 60, 90, 180, 365, 730, 1095];

double? _asDoubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

/// One thing the user is trying to stop, with the stats computed by the API
/// (`GET /addictions`, `GET /addictions/{id}`).
class QuitTracker {
  const QuitTracker({
    required this.id,
    required this.name,
    required this.active,
    required this.dailyCost,
    required this.quitAt,
    required this.cleanSeconds,
    required this.cleanDays,
    required this.bestDays,
    required this.relapses,
    required this.totalCleanDays,
    required this.moneySaved,
    required this.nextMilestoneDays,
    required this.cravings,
    required this.cravingsResisted,
    required this.logs,
  });

  final int id;
  final String name;
  final bool active;
  final double? dailyCost;

  /// Start of the CURRENT clean run (moves forward on each relapse).
  final DateTime quitAt;
  final int cleanSeconds;
  final int cleanDays;
  final int bestDays;
  final int relapses;
  final int totalCleanDays;
  final double? moneySaved;
  final int? nextMilestoneDays;
  final int cravings;
  final int cravingsResisted;

  /// Only filled by the detail endpoint (last 30 events).
  final List<QuitLog> logs;

  factory QuitTracker.fromJson(Map<String, dynamic> json) {
    final next = json['next_milestone'];
    return QuitTracker(
      id: asInt(json['id']),
      name: json['name'] as String? ?? '',
      active: json['active'] as bool? ?? true,
      dailyCost: _asDoubleOrNull(json['daily_cost']),
      quitAt: DateTime.tryParse(json['quit_at'] as String? ?? '') ?? DateTime.now(),
      cleanSeconds: asInt(json['clean_seconds']),
      cleanDays: asInt(json['clean_days']),
      bestDays: asInt(json['best_days']),
      relapses: asInt(json['relapses']),
      totalCleanDays: asInt(json['total_clean_days']),
      moneySaved: _asDoubleOrNull(json['money_saved']),
      nextMilestoneDays: next is Map<String, dynamic> ? asIntOrNull(next['days']) : null,
      cravings: asInt(json['cravings']),
      cravingsResisted: asInt(json['cravings_resisted']),
      logs: (json['logs'] as List<dynamic>? ?? const [])
          .map((e) => QuitLog.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Big number + unit for the counter: days once a full day has passed,
  /// hours before that.
  (String, String) get counter {
    if (cleanDays >= 1) return ('$cleanDays', cleanDays == 1 ? 'day' : 'days');
    final hours = cleanSeconds ~/ 3600;
    return ('$hours', hours == 1 ? 'hour' : 'hours');
  }

  /// 0..1 progress between the last milestone reached and the next one.
  double get milestoneProgress {
    final next = nextMilestoneDays;
    if (next == null) return 1;
    var prev = 0;
    for (final m in quitMilestones) {
      if (m <= cleanDays) prev = m;
    }
    final elapsedDays = cleanSeconds / 86400;
    return ((elapsedDays - prev) / (next - prev)).clamp(0.0, 1.0);
  }

  int? get daysToNextMilestone {
    final next = nextMilestoneDays;
    if (next == null) return null;
    final left = next - cleanDays;
    return left < 1 ? 1 : left;
  }
}

/// A relapse or a craving (`m_w_addiction_logs`).
class QuitLog {
  const QuitLog({
    required this.id,
    required this.isRelapse,
    required this.occurredAt,
    required this.intensity,
    required this.resisted,
    required this.trigger,
    required this.note,
  });

  final int id;
  final bool isRelapse;
  final DateTime occurredAt;
  final int? intensity;
  final bool resisted;
  final String? trigger;
  final String? note;

  factory QuitLog.fromJson(Map<String, dynamic> json) {
    return QuitLog(
      id: asInt(json['id']),
      isRelapse: json['type'] == 'relapse',
      occurredAt: DateTime.tryParse(json['occurred_at'] as String? ?? '') ?? DateTime.now(),
      intensity: asIntOrNull(json['intensity']),
      resisted: json['resisted'] as bool? ?? true,
      trigger: json['trigger'] as String?,
      note: json['note'] as String?,
    );
  }
}
