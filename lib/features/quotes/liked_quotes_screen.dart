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

final likedQuotesProvider = FutureProvider.autoDispose<List<LikedQuote>>((ref) {
  return ref.watch(likedQuotesApiProvider).list();
});

/// Every quote the user liked from the dashboard, newest first. Tap the heart
/// to remove one (with an Undo), or share it.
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

  Future<void> _unlike(BuildContext context, WidgetRef ref, LikedQuote q) async {
    final api = ref.read(likedQuotesApiProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await api.unlike(q.key);
      ref.invalidate(likedQuotesProvider);
      messenger.showSnackBar(
        SnackBar(
          content: Text(tr('Removed from your liked quotes.')),
          action: SnackBarAction(
            label: tr('Undo'),
            onPressed: () async {
              try {
                await api.like(text: q.text, source: q.source);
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotes = ref.watch(likedQuotesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Liked quotes')),
      body: quotes.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.violet)),
        error: (error, _) => ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          children: [
            const SizedBox(height: 100),
            const Icon(Icons.cloud_off, size: 44, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              error is ApiException ? error.toString() : 'Could not load your liked quotes.',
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
        data: (items) {
          if (items.isEmpty) {
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              children: const [
                SizedBox(height: 120),
                Icon(Icons.favorite_border, size: 44, color: AppColors.textMuted),
                SizedBox(height: 16),
                Text(
                  'No liked quotes yet. Tap the heart on the quote of the hour (Dashboard) to keep it here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ],
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(likedQuotesProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final q = items[index];
                final date = q.likedDate;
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
                          if (date != null)
                            Expanded(
                              child: Text(_day(date), style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            )
                          else
                            const Spacer(),
                          IconButton(
                            tooltip: tr('Share'),
                            icon: const Icon(Icons.share_outlined, size: 20, color: AppColors.textMuted),
                            onPressed: () => _share(context, q),
                          ),
                          IconButton(
                            tooltip: tr('Remove'),
                            icon: const Icon(Icons.favorite, size: 22, color: Colors.redAccent),
                            onPressed: () => _unlike(context, ref, q),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
