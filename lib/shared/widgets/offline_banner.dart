import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/text.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/theme/app_theme.dart';

/// Tells the user the app is running on saved data, and how many changes
/// are waiting to be sent. Renders nothing when everything is in sync.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(offlineStatusProvider);
    if (!status.offline && status.pending == 0) return const SizedBox.shrink();

    final text = status.offline
        ? (status.pending > 0
            ? 'Offline — ${status.pending} change(s) saved on this phone. They sync when you are back online.'
            : 'Offline — showing your saved data.')
        : '${status.pending} change(s) waiting to sync.';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
        decoration: BoxDecoration(
          color: AppColors.orange.withAlpha(30),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.orange.withAlpha(90)),
        ),
        child: Row(
          children: [
            Icon(status.offline ? Icons.cloud_off : Icons.sync, size: 18, color: AppColors.orange),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 12, height: 1.3))),
            TextButton(
              onPressed: () => ref.read(offlineStatusProvider.notifier).syncNow(),
              child: const Text('Sync now'),
            ),
          ],
        ),
      ),
    );
  }
}
