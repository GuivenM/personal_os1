import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/i18n.dart';
import '../../core/i18n/text.dart';
import '../../core/models/app_module.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/modules_provider.dart';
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
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        onTap: (value) {
          // Stats are only fetched once: refresh them each time the tab is opened.
          if (tabs[value].screen is StatsScreen) ref.invalidate(scheduleStatsProvider);
          setState(() => _index = value);
        },
        items: [for (final t in tabs) t.item],
      ),
    );
  }
}
