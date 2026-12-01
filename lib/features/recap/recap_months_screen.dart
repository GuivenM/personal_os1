import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/text.dart';
import '../../core/models/month_recap_model.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/glass_card.dart';
import 'providers/recap_providers.dart';
import 'recap_story_screen.dart';

/// Every month that has something to look back on, newest first.
class RecapMonthsScreen extends ConsumerWidget {
  const RecapMonthsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final months = ref.watch(recapMonthsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Monthly recap')),
      body: months.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load your recaps.'),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: () => ref.invalidate(recapMonthsProvider), child: const Text('Retry')),
            ],
          ),
        ),
        data: (list) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            for (final m in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => RecapStoryScreen(month: m.month)),
                  ),
                  child: Row(
                    children: [
                      Icon(m.completed ? Icons.auto_awesome : Icons.hourglass_top_outlined, color: AppColors.violet),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${monthNameOf(m.month)} ${yearOf(m.month)}',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              m.completed ? '${m.doneBlocks} blocks done' : 'This month (preview)',
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.textMuted),
                    ],
                  ),
                ),
              ),
            if (list.length == 1 && !list.first.completed)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'No recap yet. Complete a few blocks and come back next month.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted, height: 1.4),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
