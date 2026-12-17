import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/i18n.dart';
import '../../core/i18n/text.dart';
import '../../core/models/liked_quote_model.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/share_service.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/glass_card.dart';

final likedQuotesProvider = FutureProvider.autoDispose<QuotesData>((ref) {
  return ref.watch(likedQuotesApiProvider).list();
});

/// Quotes, in two tabs: "My quotes" (the ones typed in by hand, which join the
/// dashboard rotation, and the ones saved from books) and "Liked quotes" (liked
/// from the quote of the moment on the dashboard). Newest first.
class LikedQuotesScreen extends ConsumerWidget {
  const LikedQuotesScreen({super.key});

  String _day(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _share(BuildContext context, LikedQuote q) async {
    final text = q.source.isEmpty ? '"${q.text}"' : '"${q.text}"\n— ${q.source}';
    final opened = await ShareService.shareText(text);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Copied to clipboard'))));
    }
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, LikedQuote q) async {
    final api = ref.read(likedQuotesApiProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (q.custom) {
        await api.deleteOwn(q.id!);
      } else {
        await api.unlike(q.key);
      }
      ref.invalidate(likedQuotesProvider);
      messenger.showSnackBar(
        SnackBar(
          content: Text(tr('Quote removed.')),
          action: SnackBarAction(
            label: tr('Undo'),
            onPressed: () async {
              try {
                if (q.custom) {
                  await api.addOwn(text: q.text, source: q.source);
                } else {
                  await api.like(text: q.text, source: q.source);
                }
                ref.invalidate(likedQuotesProvider);
              } catch (_) {}
            },
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.toString() : tr('Something went wrong. Please try again.'))),
      );
    }
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final tabs = DefaultTabController.of(context);
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (context) => const _AddQuoteSheet(),
    );
    if (added == true) {
      ref.invalidate(likedQuotesProvider);
      tabs.animateTo(0); // the new quote lives in "My quotes"
    }
  }

  Widget _card(BuildContext context, WidgetRef ref, LikedQuote q) {
    final date = q.likedDate;
    final kind = q.custom
        ? tr('Added by you')
        : q.fromBook
            ? tr('From a book')
            : null;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '"${q.text}"',
            style: const TextStyle(fontSize: 15, height: 1.4, fontStyle: FontStyle.italic),
          ),
          if (q.source.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('— ${q.source}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  [if (kind != null) kind, if (date != null) _day(date)].join(' · '),
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ),
              IconButton(
                tooltip: tr('Share'),
                icon: const Icon(Icons.share_outlined, size: 20, color: AppColors.textMuted),
                onPressed: () => _share(context, q),
              ),
              // Book quotes are managed in their book: nothing to remove here.
              if (!q.fromBook)
                IconButton(
                  tooltip: tr('Remove'),
                  icon: q.custom
                      ? const Icon(Icons.delete_outline, size: 22, color: AppColors.textMuted)
                      : const Icon(Icons.favorite, size: 22, color: Colors.redAccent),
                  onPressed: () => _remove(context, ref, q),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _list(
    BuildContext context,
    WidgetRef ref,
    List<LikedQuote> items, {
    required IconData emptyIcon,
    required String emptyText,
  }) {
    return RefreshIndicator(
      onRefresh: () async => ref.refresh(likedQuotesProvider.future),
      child: items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 32),
              children: [
                const SizedBox(height: 120),
                Icon(emptyIcon, size: 44, color: AppColors.textMuted),
                const SizedBox(height: 16),
                Text(
                  emptyText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
              itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _card(context, ref, items[index]),
            ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotes = ref.watch(likedQuotesProvider);

    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Quotes'),
            bottom: TabBar(tabs: [Tab(text: tr('My quotes')), Tab(text: tr('Liked quotes'))]),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _add(context, ref),
            icon: const Icon(Icons.add),
            label: const Text('Add a quote'),
          ),
          body: quotes.when(
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.violet)),
            error: (error, _) => ListView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              children: [
                const SizedBox(height: 100),
                const Icon(Icons.cloud_off, size: 44, color: AppColors.textMuted),
                const SizedBox(height: 16),
                Text(
                  error is ApiException ? error.toString() : 'Could not load your quotes.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 20),
                Center(
                  child: ElevatedButton(
                    onPressed: () => ref.invalidate(likedQuotesProvider),
                    child: const Text('Retry'),
                  ),
                ),
              ],
            ),
            data: (data) => TabBarView(
              children: [
                _list(
                  context,
                  ref,
                  data.mine,
                  emptyIcon: Icons.format_quote,
                  emptyText: 'No quotes of your own yet. Add one with the + button, or save quotes from a book.',
                ),
                _list(
                  context,
                  ref,
                  data.liked,
                  emptyIcon: Icons.favorite_border,
                  emptyText: 'No liked quotes yet. Tap the heart on the quote of the hour (Dashboard) to keep it here.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet to type in a quote and where it comes from.
class _AddQuoteSheet extends ConsumerStatefulWidget {
  const _AddQuoteSheet();

  @override
  ConsumerState<_AddQuoteSheet> createState() => _AddQuoteSheetState();
}

class _AddQuoteSheetState extends ConsumerState<_AddQuoteSheet> {
  final _textController = TextEditingController();
  final _sourceController = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _textController.dispose();
    _sourceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      setState(() => _error = tr('Type the quote first.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(likedQuotesApiProvider).addOwn(text: text, source: _sourceController.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e is ApiException ? e.toString() : tr('Something went wrong. Please try again.');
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Add a quote', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            TextField(
              controller: _textController,
              autofocus: true,
              minLines: 3,
              maxLines: 6,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: tr('Quote'), alignLabelWithHint: true),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _sourceController,
              maxLength: 255,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: tr('Author or source (optional)')),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.rouge, fontSize: 13)),
            ],
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _busy ? null : _save,
              child: _busy
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
