import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/quit_api.dart';
import '../../core/models/quit_model.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/glass_card.dart';
import 'providers/quit_providers.dart';
import '../../core/i18n/i18n.dart';
import '../../core/i18n/text.dart';

class QuitDetailScreen extends ConsumerWidget {
  const QuitDetailScreen({super.key, required this.id});

  final int id;

  /// Refresh this screen and the list (which also re-registers milestones).
  void _refresh(WidgetRef ref) {
    ref.invalidate(quitDetailProvider(id));
    ref.read(quitListProvider.notifier).load();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(quitDetailProvider(id));
    final tracker = state.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(tracker?.name ?? 'Quit tracker'),
        actions: [
          if (tracker != null)
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'archive') {
                  await ref.read(quitListProvider.notifier).setActive(id, !tracker.active);
                  ref.invalidate(quitDetailProvider(id));
                } else if (v == 'delete') {
                  final ok = await _confirmDelete(context);
                  if (ok == true) {
                    await ref.read(quitListProvider.notifier).remove(id);
                    if (context.mounted) Navigator.of(context).pop();
                  }
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'archive', child: Text(tracker.active ? 'Archive' : 'Restore')),
                const PopupMenuItem(value: 'delete', child: Text('Delete for good')),
              ],
            ),
        ],
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load: $e')),
        data: (t) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _CounterCard(tracker: t),
            const SizedBox(height: 14),
            _StatsGrid(tracker: t),
            if (t.active) ...[
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.violet, padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () => _showCravingSheet(context, ref, t, () => _refresh(ref)),
                icon: const Icon(Icons.bolt_outlined),
                label: const Text("I'm having a craving"),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () => _showSlipSheet(context, ref, t, () => _refresh(ref)),
                icon: const Icon(Icons.refresh),
                label: const Text('I slipped'),
              ),
            ],
            const SizedBox(height: 22),
            const Text('History', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (t.logs.isEmpty)
              const Text('Nothing logged yet.', style: TextStyle(color: AppColors.textMuted))
            else
              for (final log in t.logs) _LogTile(log: log),
          ],
        ),
      ),
    );
  }
}

Future<bool?> _confirmDelete(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete for good?'),
      content: const Text('This removes the counter and all its history. It cannot be undone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Delete', style: TextStyle(color: AppColors.rouge)),
        ),
      ],
    ),
  );
}

class _CounterCard extends StatelessWidget {
  const _CounterCard({required this.tracker});

  final QuitTracker tracker;

  @override
  Widget build(BuildContext context) {
    final (value, unit) = tracker.counter;
    final left = tracker.daysToNextMilestone;
    final next = tracker.nextMilestoneDays;

    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w800, color: AppColors.violet, height: 1)),
          const SizedBox(height: 4),
          Text('$unit clean', style: const TextStyle(fontSize: 16, color: AppColors.textSecondary)),
          if (next != null) ...[
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: tracker.milestoneProgress,
                minHeight: 10,
                backgroundColor: AppColors.borderGlass,
                color: AppColors.teal,
              ),
            ),
            const SizedBox(height: 8),
            Text('Next milestone: $next days · ${left ?? 1} to go',
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ] else ...[
            const SizedBox(height: 14),
            const Text('🏆 Every milestone reached', style: TextStyle(color: AppColors.orange, fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.tracker});

  final QuitTracker tracker;

  @override
  Widget build(BuildContext context) {
    String money(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

    final items = <(String, String)>[
      ('Best run', '${tracker.bestDays} d'),
      ('Slips', '${tracker.relapses}'),
      ('Cravings held', '${tracker.cravingsResisted}/${tracker.cravings}'),
      if (tracker.moneySaved != null) ('Saved', money(tracker.moneySaved!)),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (label, value) in items)
          SizedBox(
            width: (MediaQuery.of(context).size.width - 40 - 10) / 2,
            child: GlassCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _LogTile extends StatelessWidget {
  const _LogTile({required this.log});

  final QuitLog log;

  @override
  Widget build(BuildContext context) {
    final d = log.occurredAt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    final when = '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';

    final title = log.isRelapse ? 'Slip' : 'Craving held${log.intensity != null ? ' · intensity ${log.intensity}/5' : ''}';
    final details = [if (log.trigger != null) 'Trigger: ${log.trigger}', if (log.note != null) log.note!].join('\n');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(log.isRelapse ? Icons.refresh : Icons.bolt_outlined,
                size: 20, color: log.isRelapse ? AppColors.orange : AppColors.teal),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(when, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(details, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

Future<void> _showCravingSheet(BuildContext context, WidgetRef ref, QuitTracker t, VoidCallback onDone) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _LogSheet(
      ref: ref,
      title: 'A craving. You are still here.',
      message: 'Cravings pass, usually within minutes. Logging it counts as a win.',
      confirmLabel: 'Log it · I held on',
      withIntensity: true,
      onSubmit: (api, intensity, trigger, note) => api.craving(t.id, intensity: intensity, trigger: trigger, note: note),
      onDone: onDone,
    ),
  );
}

Future<void> _showSlipSheet(BuildContext context, WidgetRef ref, QuitTracker t, VoidCallback onDone) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _LogSheet(
      ref: ref,
      title: 'A slip is not the end.',
      message: 'The counter restarts now, but your best run (${t.bestDays} days) and everything you built stay. '
          'If it keeps being hard to handle alone, talking to someone you trust or a professional can help.',
      confirmLabel: 'Log it and restart',
      withIntensity: false,
      onSubmit: (api, intensity, trigger, note) => api.relapse(t.id, trigger: trigger, note: note),
      onDone: onDone,
    ),
  );
}

class _LogSheet extends StatefulWidget {
  const _LogSheet({
    required this.ref,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.withIntensity,
    required this.onSubmit,
    required this.onDone,
  });

  final WidgetRef ref;
  final String title;
  final String message;
  final String confirmLabel;
  final bool withIntensity;
  final Future<void> Function(QuitApi api, int? intensity, String? trigger, String? note) onSubmit;
  final VoidCallback onDone;

  @override
  State<_LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends State<_LogSheet> {
  final _trigger = TextEditingController();
  final _note = TextEditingController();
  int? _intensity;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _trigger.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSubmit(
        widget.ref.read(quitApiProvider),
        _intensity,
        _trigger.text.trim(),
        _note.text.trim(),
      );
      widget.onDone();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(widget.message, style: const TextStyle(color: AppColors.textSecondary, height: 1.4)),
            if (widget.withIntensity) ...[
              const SizedBox(height: 14),
              const Text('How strong? (optional)', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 1; i <= 5; i++)
                    ChoiceChip(
                      label: Text('$i'),
                      selected: _intensity == i,
                      onSelected: (sel) => setState(() => _intensity = sel ? i : null),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _trigger,
              decoration: InputDecoration(labelText: tr('What set it off? (optional)'), border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _note,
              maxLines: 2,
              decoration: InputDecoration(labelText: tr('Note (optional)'), border: OutlineInputBorder()),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.rouge)),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.violet),
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(widget.confirmLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
