import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/i18n.dart';
import '../../core/models/app_module.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/modules_provider.dart';
import '../../core/theme/app_theme.dart';
import '../books/books_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../more/more_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../schedule/schedule_screen.dart';
import '../stats/stats_screen.dart';

class _Tab {
  const _Tab(this.screen, this.item);
  final Widget screen;
  final BottomNavigationBarItem item;
}

/// Root shell hosting the bottom navigation:
/// Dashboard · Planning · Books (optional module) · Stats · More.
/// Right after sign-up it first shows the welcome tour.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> with WidgetsBindingObserver {
  int _index = 0;
  Timer? _syncTimer;
  bool _tourDone = false;
  late final Future<bool> _tourPending = ref.read(storageServiceProvider).readOnboardingPending();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Changes made offline are sent as soon as there is a connection: when the
    // app opens, when it comes back to the foreground, and every 30 seconds.
    final status = ref.read(offlineStatusProvider.notifier);
    status.refreshPending();
    status.syncNow();
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) => status.syncNow());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _syncTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.read(offlineStatusProvider.notifier).syncNow();
  }

  Future<void> _finishTour() async {
    await ref.read(storageServiceProvider).saveOnboardingPending(false);
    if (!mounted) return;
    setState(() {
      _tourDone = true;
      _index = 1; // land on Planning to review the starter week
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _tourPending,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: SizedBox.shrink());
        }
        if (snapshot.data == true && !_tourDone) {
          return OnboardingScreen(onFinished: _finishTour);
        }
        return _shell();
      },
    );
  }

  Widget _shell() {
    final modules = ref.watch(enabledModulesProvider);

    final tabs = <_Tab>[
      _Tab(
        const DashboardScreen(),
        BottomNavigationBarItem(icon: const Icon(Icons.dashboard_outlined), activeIcon: const Icon(Icons.dashboard), label: tr('Dashboard')),
      ),
      _Tab(
        const ScheduleScreen(),
        BottomNavigationBarItem(icon: const Icon(Icons.calendar_today_outlined), activeIcon: const Icon(Icons.calendar_today), label: tr('Planning')),
      ),
      if (modules.contains(AppModule.books))
        _Tab(
          const BooksScreen(),
          BottomNavigationBarItem(icon: const Icon(Icons.menu_book_outlined), activeIcon: const Icon(Icons.menu_book), label: tr('Books')),
        ),
      _Tab(
        const StatsScreen(),
        BottomNavigationBarItem(icon: const Icon(Icons.bar_chart_outlined), activeIcon: const Icon(Icons.bar_chart), label: tr('Stats')),
      ),
      _Tab(
        const MoreScreen(),
        BottomNavigationBarItem(icon: const Icon(Icons.more_horiz), label: tr('More')),
      ),
    ];

    // The number of tabs changes when Books is switched on/off.
    final index = _index.clamp(0, tabs.length - 1);

    return Scaffold(
      body: IndexedStack(index: index, children: [for (final t in tabs) t.screen]),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _PendingDeletionBanner(),
          BottomNavigationBar(
            currentIndex: index,
            onTap: (value) {
              // Stats are only fetched once: refresh them each time the tab is opened.
              if (tabs[value].screen is StatsScreen) ref.invalidate(scheduleStatsProvider);
              setState(() => _index = value);
            },
            items: [for (final t in tabs) t.item],
          ),
        ],
      ),
    );
  }
}

/// Shown while the account is scheduled for deletion: says when, and lets the
/// user keep the account.
class _PendingDeletionBanner extends ConsumerStatefulWidget {
  const _PendingDeletionBanner();

  @override
  ConsumerState<_PendingDeletionBanner> createState() => _PendingDeletionBannerState();
}

class _PendingDeletionBannerState extends ConsumerState<_PendingDeletionBanner> {
  bool _busy = false;

  String _day(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _keep() async {
    setState(() => _busy = true);
    try {
      await ref.read(authServiceProvider.notifier).restoreAccount();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Something went wrong. Please try again.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = ref.watch(authServiceProvider.select((s) => s.user?.deletionDate));
    if (date == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      color: AppColors.rouge.withOpacity(0.18),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              tr('Your account will be deleted on {0}.', [_day(date)]),
              style: const TextStyle(fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: _busy ? null : _keep,
            child: Text(tr('Keep my account')),
          ),
        ],
      ),
    );
  }
}
