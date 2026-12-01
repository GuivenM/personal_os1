import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/text.dart';
import '../../core/models/month_recap_model.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';
import 'providers/recap_providers.dart';
import 'recap_story_screen.dart';

/// On the dashboard, in the first days of a month: last month's recap is ready.
/// Disappears once watched (or dismissed).
class RecapBanner extends ConsumerWidget {
  const RecapBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(recapBannerMonthProvider).value;
    if (month == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => RecapStoryScreen(month: month)),
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(colors: [Color(0xFF6C5CE7), Color(0xFFEC4899)]),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Your ${monthNameOf(month)} recap is ready',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
                const Text('Watch', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70, size: 18),
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    await ref.read(storageServiceProvider).writeCache(recapSeenKey(month), '1');
                    ref.invalidate(recapBannerMonthProvider);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
