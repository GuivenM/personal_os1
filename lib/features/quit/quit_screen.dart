import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/quit_model.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/glass_card.dart';
import 'providers/quit_providers.dart';
import 'quit_detail_screen.dart';
import '../../core/i18n/i18n.dart';
import '../../core/i18n/text.dart';

/// Things you're trying to stop. Private by design: neutral name in the
/// menu, neutral notifications, and the app's PIN lock still applies.
class QuitScreen extends ConsumerWidget {
  const QuitScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(quitListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Quit tracker')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.violet,
        foregroundColor: Colors.white,
        onPressed: () => _showAddSheet(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Could not load: $e', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: () => ref.read(quitListProvider.notifier).load(), child: const Text('Retry')),
              ],
            ),
          ),
        ),
        data: (list) {
          if (list.isEmpty) return const _EmptyState();
          final active = list.where((t) => t.active).toList();
          final archived = list.where((t) => !t.active).toList();
          return RefreshIndicator(
            onRefresh: () => ref.read(quitListProvider.notifier).load(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
              children: [
                for (final t in active) _TrackerCard(tracker: t),
                if (archived.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(4, 16, 4, 8),
                    child: Text('Archived', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                  ),
                  for (final t in archived) _TrackerCard(tracker: t, muted: true),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🛡️', style: TextStyle(fontSize: 56)),
            SizedBox(height: 12),
            Text('Nothing tracked yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            SizedBox(height: 8),
            Text(
              'Add something you want to stop. You get a counter of days without a slip, '
              'milestones, and a place to log cravings — slips included, with no judgment.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackerCard extends StatelessWidget {
  const _TrackerCard({required this.tracker, this.muted = false});

  final QuitTracker tracker;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final (value, unit) = tracker.counter;
    final left = tracker.daysToNextMilestone;
    final next = tracker.nextMilestoneDays;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: muted ? 0.55 : 1,
        child: GlassCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => QuitDetailScreen(id: tracker.id)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tracker.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(value, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.violet, height: 1)),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text('$unit clean', style: const TextStyle(color: AppColors.textSecondary)),
                  ),
                ],
              ),
              if (next != null && !muted) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: tracker.milestoneProgress,
                    minHeight: 8,
                    backgroundColor: AppColors.borderGlass,
                    color: AppColors.teal,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Next: $next days · ${left ?? 1} to go',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showAddSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _AddSheet(ref: ref),
  );
}

class _AddSheet extends StatefulWidget {
  const _AddSheet({required this.ref});

  final WidgetRef ref;

  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  final _name = TextEditingController();
  final _days = TextEditingController();
  final _cost = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _days.dispose();
    _cost.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give it a name.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.ref.read(quitListProvider.notifier).add(
            name: name,
            dailyCost: double.tryParse(_cost.text.trim().replaceAll(',', '.')),
            daysAlready: int.tryParse(_days.text.trim()) ?? 0,
          );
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
            const Text('What do you want to stop?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: tr('Name'), border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _days,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr('Days already clean (optional)'),
                helperText: tr('Leave empty to start counting now.'),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _cost,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: tr('Cost per day (optional)'),
                helperText: tr('To see how much you save.'),
                border: OutlineInputBorder(),
              ),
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
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Start tracking'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
