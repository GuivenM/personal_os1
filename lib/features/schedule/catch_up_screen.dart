import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/i18n.dart';
import '../../core/i18n/text.dart';
import '../../core/offline/pending_update.dart' show dateKey;
import '../../core/theme/app_theme.dart';
import 'providers/schedule_providers.dart';
import 'widgets/block_card.dart';

/// Check the blocks of a previous day that were forgotten. Yesterday is shown
/// first; the chips go back [_daysBack] days.
class CatchUpScreen extends ConsumerStatefulWidget {
  const CatchUpScreen({super.key});

  @override
  ConsumerState<CatchUpScreen> createState() => _CatchUpScreenState();
}

class _CatchUpScreenState extends ConsumerState<CatchUpScreen> {
  static const _daysBack = 7;
  static const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  int _selected = 1; // days ago: 1 = yesterday

  DateTime _day(int daysAgo) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).subtract(Duration(days: daysAgo));
  }

  String _short(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

  String _chipLabel(int daysAgo) {
    if (daysAgo == 1) return tr('Yesterday');
    final d = _day(daysAgo);
    final name = tr(_weekdays[d.weekday - 1]);
    return '${name.length > 3 ? name.substring(0, 3) : name} ${_short(d)}';
  }

  @override
  Widget build(BuildContext context) {
    final day = _day(_selected);
    final date = dateKey(day);
    final schedule = ref.watch(pastDayScheduleProvider(date));

    return Scaffold(
      appBar: AppBar(title: const Text('Catch up')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Text(
              'Check the blocks you forgot to mark. You can go back 7 days.',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _daysBack,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final daysAgo = index + 1;
                return ChoiceChip(
                  label: Text(_chipLabel(daysAgo)),
                  selected: _selected == daysAgo,
                  onSelected: (_) => setState(() => _selected = daysAgo),
                );
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(pastDayScheduleProvider(date).notifier).load(),
              child: schedule.when(
                loading: () => ListView(
                  children: const [
                    SizedBox(height: 160),
                    Center(child: CircularProgressIndicator(color: AppColors.violet)),
                  ],
                ),
                error: (error, _) => ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    const SizedBox(height: 80),
                    const Icon(Icons.cloud_off, size: 44, color: AppColors.textMuted),
                    const SizedBox(height: 16),
                    Text(
                      error is ApiException ? error.message : 'Could not load this day.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: ElevatedButton(
                        onPressed: () => ref.read(pastDayScheduleProvider(date).notifier).load(),
                        child: const Text('Retry'),
                      ),
                    ),
                  ],
                ),
                data: (data) {
                  if (data.blocks.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      children: const [
                        SizedBox(height: 80),
                        Icon(Icons.event_busy, size: 44, color: AppColors.textMuted),
                        SizedBox(height: 16),
                        Text(
                          'No blocks on this day.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    );
                  }

                  final total = data.blocks.length;
                  final done = data.blocks.where((b) => b.status == 'done').length;
                  final pending = data.blocks.where((b) => b.status == 'pending').length;

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: total == 0 ? 0 : done / total,
                                minHeight: 8,
                                backgroundColor: AppColors.surfaceGlass,
                                valueColor: const AlwaysStoppedAnimation(AppColors.violet),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('$done/$total',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                      if (pending > 0) ...[
                        const SizedBox(height: 6),
                        Text('$pending ${tr('not checked yet')}',
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      ],
                      const SizedBox(height: 14),
                      for (final block in data.blocks) ...[
                        BlockCard(
                          block: block,
                          onSetStatus: (status) =>
                              ref.read(pastDayScheduleProvider(date).notifier).setStatus(block, status),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
