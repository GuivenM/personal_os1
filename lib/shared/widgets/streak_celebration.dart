import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart' hide Text;

import '../../core/services/streak_milestones.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/text.dart';

/// Full-screen-ish congratulation with confetti. Bigger and longer for the
/// 28-day milestones.
Future<void> showStreakCelebration(BuildContext context, StreakMilestone milestone) {
  return showDialog<void>(
    context: context,
    builder: (_) => _StreakCelebrationDialog(milestone: milestone),
  );
}

class _StreakCelebrationDialog extends StatefulWidget {
  const _StreakCelebrationDialog({required this.milestone});

  final StreakMilestone milestone;

  @override
  State<_StreakCelebrationDialog> createState() => _StreakCelebrationDialogState();
}

class _StreakCelebrationDialogState extends State<_StreakCelebrationDialog> {
  late final ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(
      duration: Duration(seconds: widget.milestone.big ? 5 : 2),
    )..play();
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.milestone;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: m.big ? AppColors.orange : AppColors.violet, width: m.big ? 2 : 1),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(m.big ? '🏆' : '🔥', style: TextStyle(fontSize: m.big ? 72 : 56)),
                const SizedBox(height: 12),
                Text(
                  m.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 8),
                Text(
                  m.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.violet),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(m.big ? 'Legend mode' : 'Keep going'),
                ),
              ],
            ),
          ),
          ConfettiWidget(
            confettiController: _confetti,
            blastDirection: pi / 2,
            maxBlastForce: m.big ? 20 : 12,
            minBlastForce: 6,
            emissionFrequency: m.big ? 0.12 : 0.08,
            numberOfParticles: m.big ? 40 : 24,
            gravity: 0.25,
            colors: const [AppColors.violet, AppColors.teal, AppColors.orange, AppColors.vert],
          ),
        ],
      ),
    );
  }
}
