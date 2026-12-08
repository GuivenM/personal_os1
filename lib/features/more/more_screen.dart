import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/auth_service.dart';
import '../../core/models/app_module.dart';
import '../../core/services/lock_service.dart';
import '../../core/services/modules_provider.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/coming_soon.dart';
import '../auth/pin_setup_screen.dart';
import '../health/health_screen.dart';
import '../journal/journal_screen.dart';
import '../learning/learning_screen.dart';
import '../modules/modules_screen.dart';
import 'language_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../music/music_screen.dart';
import '../quit/quit_screen.dart';
import '../quotes/liked_quotes_screen.dart';
import '../recap/recap_months_screen.dart';
import '../spiritual/spiritual_screen.dart';
import '../vision/vision_screen.dart';
import '../../core/i18n/text.dart';
import '../../core/i18n/i18n.dart';
import '../../core/api/api_client.dart';

class _MoreItem {
  const _MoreItem({required this.label, required this.icon, this.builder, this.onTap, this.module});
  final String label;
  final IconData icon;
  final WidgetBuilder? builder;
  final VoidCallback? onTap;

  /// Optional module this entry belongs to; hidden when it is switched off.
  final AppModule? module;
}

final _items = <_MoreItem>[
  _MoreItem(label: 'Journal', icon: Icons.edit_note_outlined, builder: (context) => const JournalScreen(), module: AppModule.journal),
  _MoreItem(label: 'Vision & Goals', icon: Icons.flag_outlined, builder: (context) => const VisionScreen(), module: AppModule.vision),
  _MoreItem(label: 'Learning', icon: Icons.school_outlined, builder: (context) => const LearningScreen(), module: AppModule.learning),
  _MoreItem(label: 'Music', icon: Icons.music_note_outlined, builder: (context) => const MusicScreen(), module: AppModule.music),
  _MoreItem(label: 'Health', icon: Icons.favorite_outline, builder: (context) => const HealthScreen(), module: AppModule.health),
  _MoreItem(label: 'Quit tracker', icon: Icons.shield_outlined, builder: (context) => const QuitScreen(), module: AppModule.quit),
  _MoreItem(label: 'Spiritual', icon: Icons.self_improvement_outlined, builder: (context) => const SpiritualScreen(), module: AppModule.spiritual),
  _MoreItem(label: 'Liked quotes', icon: Icons.favorite_border, builder: (context) => const LikedQuotesScreen()),
  _MoreItem(label: 'Monthly recap', icon: Icons.auto_awesome_outlined, builder: (context) => const RecapMonthsScreen()),
  _MoreItem(label: 'Choose modules', icon: Icons.tune, builder: (context) => const ModulesScreen()),
  _MoreItem(label: 'Language', icon: Icons.language, builder: (context) => const LanguageScreen()),
  _MoreItem(
    label: 'How it works',
    icon: Icons.help_outline,
    builder: (context) => OnboardingScreen(replay: true, onFinished: () => Navigator.of(context).pop()),
  ),
  _MoreItem(
    label: 'Send test notification',
    icon: Icons.notifications_active_outlined,
    onTap: () => NotificationService.instance.showTestNotification(),
  ),
];

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules = ref.watch(enabledModulesProvider);
    final items = _items.where((i) => i.module == null || modules.contains(i.module)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        itemCount: items.length + 1,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == items.length) return const _SecuritySection();
          final item = items[index];
          return Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                if (item.onTap != null) {
                  item.onTap!();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${item.label} sent.')),
                  );
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: item.builder ?? (context) => ComingSoon(title: item.label, icon: item.icon),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderGlass),
                ),
                child: Row(
                  children: [
                    Icon(item.icon, color: AppColors.violet, size: 22),
                    const SizedBox(width: 14),
                    Expanded(child: Text(item.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                    const Icon(Icons.chevron_right, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// PIN / fingerprint settings.
class _SecuritySection extends ConsumerWidget {
  const _SecuritySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lock = ref.watch(lockServiceProvider);
    final lockNotifier = ref.read(lockServiceProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 14, bottom: 10, left: 4),
          child: Text(
            'SECURITY',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMuted),
          ),
        ),
        _SecurityTile(
          icon: Icons.pin_outlined,
          label: lock.hasPin ? 'Change PIN' : 'Set a PIN',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const PinSetupScreen()),
          ),
        ),
        if (lock.hasPin) ...[
          if (lock.biometricAvailable) ...[
            const SizedBox(height: 10),
            _SecurityTile(
              icon: Icons.fingerprint,
              label: 'Fingerprint unlock',
              trailing: Switch(
                value: lock.biometricEnabled,
                activeColor: AppColors.violet,
                onChanged: (value) async {
                  final ok = await lockNotifier.setBiometricEnabled(value);
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Fingerprint could not be changed.')),
                    );
                  }
                },
              ),
            ),
          ],
          const SizedBox(height: 10),
          _SecurityTile(
            icon: Icons.lock_outline,
            label: 'Lock now',
            onTap: () => ref.read(authServiceProvider.notifier).lock(),
          ),
          const SizedBox(height: 10),
          _SecurityTile(
            icon: Icons.no_encryption_gmailerrorred_outlined,
            label: 'Remove PIN',
            onTap: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Remove PIN?'),
                  content: const Text('The app will open without asking for a PIN or fingerprint.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
                    TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Remove')),
                  ],
                ),
              );
              if (confirmed == true) await lockNotifier.removePin();
            },
          ),
        ],
        const SizedBox(height: 10),
        _SecurityTile(
          icon: Icons.delete_forever_outlined,
          label: 'Delete account',
          onTap: () => _confirmDeleteAccount(context, ref),
        ),
      ],
    );
  }
}

/// Asks for the password, then permanently deletes the account and its data.
Future<void> _confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
  final controller = TextEditingController();
  final auth = ref.read(authServiceProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);
  String? error;
  var busy = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) => AlertDialog(
        title: const Text('Delete account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your account and all your data (schedule, streaks, books, journal and the rest) will be deleted after a grace period. Log in again before then and tap Keep my account to cancel.'),
            const SizedBox(height: 10),
            const Text('Only anonymous information is kept, nothing that identifies you: which quotes were liked, and general usage numbers such as the modules used.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              obscureText: true,
              autofocus: true,
              decoration: InputDecoration(labelText: tr('Enter your password to confirm')),
            ),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(error!, style: const TextStyle(color: AppColors.rouge, fontSize: 13)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: busy
                ? null
                : () async {
                    if (controller.text.isEmpty) {
                      setState(() => error = tr('Enter your password'));
                      return;
                    }
                    setState(() {
                      busy = true;
                      error = null;
                    });
                    try {
                      final scheduledAt = await auth.deleteAccount(password: controller.text);
                      if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                      final d = DateTime.tryParse((scheduledAt ?? '').replaceFirst(' ', 'T'));
                      final day = d == null
                          ? ''
                          : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
                      messenger.showSnackBar(SnackBar(
                        content: Text(tr('Your account will be deleted on {0}. Log in again before then to keep it.', [day])),
                      ));
                    } catch (e) {
                      setState(() {
                        busy = false;
                        error = e is ApiException ? e.toString() : tr('Something went wrong. Please try again.');
                      });
                    }
                  },
            child: const Text('Delete my account', style: TextStyle(color: AppColors.rouge)),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
}

class _SecurityTile extends StatelessWidget {
  const _SecurityTile({required this.icon, required this.label, this.onTap, this.trailing});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: trailing != null ? 8 : 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderGlass),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.violet, size: 22),
              const SizedBox(width: 14),
              Expanded(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
              trailing ?? const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
