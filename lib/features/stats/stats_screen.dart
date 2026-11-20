import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/i18n.dart';
import '../../core/i18n/text.dart';
import '../../core/models/stats_model.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/glass_card.dart';

final scheduleStatsProvider = FutureProvider.autoDispose<ScheduleStats>((ref) {
  return ref.read(scheduleApiProvider).getStats();
});

const List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const List<String> _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _dateLabel(DateTime d) => '${tr(_weekdays[d.weekday - 1])} ${d.day} ${tr(_months[d.month - 1])}';

String _percent(double? v) => v == null ? '—' : '${(v * 100).round()}%';

/// Progress at a glance: a calendar heatmap of the last weeks, streaks,
/// completion rates and your strongest weekdays.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(scheduleStatsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load your stats.'),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: () => ref.invalidate(scheduleStatsProvider), child: const Text('Retry')),
              ],
            ),
          ),
        ),
        data: (stats) => RefreshIndicator(
          onRefresh: () => ref.refresh(scheduleStatsProvider.future),
          child: _StatsBody(stats: stats),
        ),
      ),
    );
  }
}

class _StatsBody extends StatefulWidget {
  const _StatsBody({required this.stats});

  final ScheduleStats stats;

  @override
  State<_StatsBody> createState() => _StatsBodyState();
}

class _StatsBodyState extends State<_StatsBody> {
  StatsDay? _selected;

  @override
  Widget build(BuildContext context) {
    final stats = widget.stats;
    final summary = stats.summary;
    final tileWidth = (MediaQuery.of(context).size.width - 40 - 10) / 2;

    Widget tile(String value, String label) => SizedBox(
          width: tileWidth,
          child: GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
        );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            tile('🔥 ${summary.streak}', 'Current streak'),
            tile('🏆 ${summary.bestStreak}', 'Best streak'),
            tile('${summary.perfectDays}', 'Perfect days'),
            tile('${summary.doneBlocks}', 'Blocks done'),
          ],
        ),
        const SizedBox(height: 22),
        _Title('Last ${stats.weekCount} weeks'),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: stats.days.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Your stats appear after your first days. Keep going!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary, height: 1.4),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Heatmap(stats: stats, selected: _selected?.date, onSelect: (d) => setState(() => _selected = d)),
                    const SizedBox(height: 12),
                    Text(
                      _selected == null ? 'Tap a day to see its details.' : _describe(_selected!),
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 10),
                    const _Legend(),
                  ],
                ),
        ),
        const SizedBox(height: 22),
        const _Title('Completion'),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _RateBar(label: 'Last 7 days', value: summary.rate7),
              const SizedBox(height: 14),
              _RateBar(label: 'Last 30 days', value: summary.rate30),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const _Title('By weekday'),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (var i = 0; i < 7; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: i == 6 ? 0 : 10),
                  child: _WeekdayBar(label: _weekdays[i], value: summary.byWeekday[i]),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'A perfect day means every planned block was done.',
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ],
    );
  }

  String _describe(StatsDay day) {
    final label = _dateLabel(day.date);
    return day.total == 0 ? '$label · no blocks planned' : '$label · ${day.done}/${day.total} blocks';
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700));
}

Color _cellColor(StatsDay? day) {
  if (day == null) return AppColors.borderGlass.withAlpha(70); // before you started, or the future
  if (day.total == 0) return AppColors.borderGlass.withAlpha(140); // nothing planned
  if (day.done == 0) return AppColors.rouge.withAlpha(70); // missed
  if (day.perfect) return AppColors.teal;
  return AppColors.violet.withAlpha(day.ratio < 0.5 ? 110 : 190);
}

class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.stats, required this.selected, required this.onSelect});

  final ScheduleStats stats;
  final DateTime? selected;
  final ValueChanged<StatsDay> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final weeks = stats.weekCount;
        const gap = 3.0;
        final cell = ((constraints.maxWidth - gap * (weeks - 1)) / weeks).clamp(8.0, 24.0);

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var w = 0; w < weeks; w++)
              Padding(
                padding: EdgeInsets.only(right: w == weeks - 1 ? 0 : gap),
                child: Column(
                  children: [
                    for (var d = 0; d < 7; d++)
                      Padding(
                        padding: EdgeInsets.only(bottom: d == 6 ? 0 : gap),
                        child: _cell(stats.dayAt(w, d), stats.dateAt(w, d), cell),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _cell(StatsDay? day, DateTime date, double size) {
    final isSelected = selected != null &&
        selected!.year == date.year &&
        selected!.month == date.month &&
        selected!.day == date.day;

    return GestureDetector(
      onTap: day == null ? null : () => onSelect(day),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: _cellColor(day),
          borderRadius: BorderRadius.circular(size * 0.25),
          border: isSelected ? Border.all(color: AppColors.textPrimary, width: 1.5) : null,
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget swatch(Color color) => Container(
          width: 12,
          height: 12,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        );

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        const Text('Less', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
        const SizedBox(width: 4),
        swatch(AppColors.rouge.withAlpha(70)),
        swatch(AppColors.violet.withAlpha(110)),
        swatch(AppColors.violet.withAlpha(190)),
        swatch(AppColors.teal),
        const SizedBox(width: 4),
        const Text('More', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ],
    );
  }
}

class _RateBar extends StatelessWidget {
  const _RateBar({required this.label, required this.value});

  final String label;
  final double? value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            Text(_percent(value), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: value ?? 0,
            minHeight: 8,
            backgroundColor: AppColors.borderGlass,
            color: AppColors.teal,
          ),
        ),
      ],
    );
  }
}

class _WeekdayBar extends StatelessWidget {
  const _WeekdayBar({required this.label, required this.value});

  final String label;
  final double? value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 44, child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: value ?? 0,
              minHeight: 8,
              backgroundColor: AppColors.borderGlass,
              color: AppColors.violet,
            ),
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(_percent(value), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
