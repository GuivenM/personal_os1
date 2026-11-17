import 'package:flutter/material.dart' hide Text;

import '../../core/models/schedule_model.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/text.dart';

/// One-line explanation of the weekly streak freeze. Renders nothing when
/// the API doesn't report a freeze or there is no streak to protect.
class StreakFreezeNote extends StatelessWidget {
  const StreakFreezeNote({super.key, required this.freeze, required this.streak});

  final StreakFreeze? freeze;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final f = freeze;
    if (f == null || streak <= 0) return const SizedBox.shrink();

    final text = f.usedThisWeek
        ? '🧊 Freeze used this week — it comes back on Monday.'
        : "🧊 Streak freeze ready — one missed day this week won't break your streak.";

    return Text(text, style: const TextStyle(fontSize: 12, color: AppColors.textMuted, height: 1.3));
  }
}
