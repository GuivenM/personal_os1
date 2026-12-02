import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/text.dart';
import '../../core/models/app_module.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/modules_provider.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_theme.dart';

/// Welcome tour shown once after sign-up (and again from More → How it works):
/// the idea in three screens, then a choice of modules.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished, this.replay = false});

  /// Called when the tour is finished or skipped.
  final VoidCallback onFinished;

  /// Replaying from the menu: no module step, nothing is saved.
  final bool replay;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  late final Set<AppModule> _chosen = {...ref.read(enabledModulesProvider)};
  int _page = 0;
  bool _finishing = false;

  int get _pageCount => widget.replay ? 3 : 4;
  bool get _isLast => _page == _pageCount - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    if (!widget.replay) {
      try {
        await ref.read(authServiceProvider.notifier).setModules(_chosen);
      } catch (_) {
        // Not blocking: modules can be changed later in More → Choose modules.
      }
    }
    widget.onFinished();
  }

  void _next() {
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: TextButton(
                  onPressed: _finishing ? null : _finish,
                  child: Text(_isLast ? ' ' : 'Skip'),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  const _InfoPage(
                    emoji: '🗓️',
                    title: 'Your day, in blocks',
                    body: 'Your week is a set of time blocks: morning routine, focus time, exercise... '
                        'We prepared a starter week for you. Make it yours in Planning → Edit, '
                        'or import a schedule you already have in a spreadsheet.',
                  ),
                  _InfoPage(
                    emoji: '🔔',
                    title: 'Reminders that find you',
                    body: 'You get a notification 5 minutes before each block, even when the app is closed. '
                        'Tap Done right from the notification.',
                    extra: OutlinedButton.icon(
                      onPressed: () => NotificationService.instance.showTestNotification(),
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Send a test notification'),
                    ),
                  ),
                  const _InfoPage(
                    emoji: '🔥',
                    title: 'Keep your streak',
                    body: 'Complete at least one block a day to grow your streak. '
                        'Missed a day? One freeze per week protects it. You will celebrate every 7 days.',
                  ),
                  if (!widget.replay) _modulesPage(),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pageCount; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 8,
                    width: i == _page ? 24 : 8,
                    decoration: BoxDecoration(
                      color: i == _page ? AppColors.violet : AppColors.borderGlass,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.violet,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _finishing ? null : _next,
                  child: Text(_isLast ? (widget.replay ? 'Done' : 'Review my week') : 'Next'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modulesPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 8, 28, 8),
      child: Column(
        children: [
          const Icon(Icons.extension_outlined, size: 56, color: AppColors.violet),
          const SizedBox(height: 12),
          const Text(
            'Make it yours',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Pick what you want to use. You can change this anytime in More → Choose modules.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 12),
          for (final m in AppModule.catalog)
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.violet,
              value: _chosen.contains(m),
              onChanged: (on) => setState(() => on == true ? _chosen.add(m) : _chosen.remove(m)),
              title: Text(m.label),
              subtitle: Text(m.description, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ),
        ],
      ),
    );
  }
}

class _InfoPage extends StatelessWidget {
  const _InfoPage({required this.emoji, required this.title, required this.body, this.extra});

  final String emoji;
  final String title;
  final String body;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 72)),
          const SizedBox(height: 20),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.5),
          ),
          if (extra != null) ...[const SizedBox(height: 20), extra!],
        ],
      ),
    );
  }
}
