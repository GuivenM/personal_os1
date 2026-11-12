import 'storage_service.dart';

/// A streak value worth celebrating: every 7 days, and a "big" one every 28.
class StreakMilestone {
  const StreakMilestone(this.streak);

  final int streak;

  /// 28, 56, 84... (4 weeks and up) get the big celebration.
  bool get big => streak % 28 == 0;

  int get weeks => streak ~/ 7;

  String get title => big ? '🏆 $streak days. Incredible.' : '🔥 $streak-day streak!';

  String get message {
    if (big) {
      return '$weeks weeks without breaking the chain. '
          'This is no longer a streak, it is who you are now.';
    }
    if (weeks == 1) return 'One full week of showing up. Keep going.';
    return '$weeks weeks in a row. The habit is real.';
  }
}

class StreakMilestones {
  StreakMilestones._();

  /// Compares [streak] with the last value seen and returns a milestone only
  /// when it just reached a new multiple of 7. Safe to call as often as you
  /// like: the same streak value is never celebrated twice.
  ///
  /// The very first call on an install only records the current value, so
  /// an already-long streak doesn't trigger a surprise celebration.
  static Future<StreakMilestone?> check(int streak, StorageService storage) async {
    final last = await storage.readLastStreak();
    await storage.saveLastStreak(streak);
    if (last == null) return null;
    if (streak <= 0 || streak % 7 != 0 || streak == last) return null;
    return StreakMilestone(streak);
  }
}
