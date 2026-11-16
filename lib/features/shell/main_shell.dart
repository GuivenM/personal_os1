import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/app_module.dart';
import '../../core/services/modules_provider.dart';
import '../../shared/widgets/coming_soon.dart';
import '../books/books_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../schedule/schedule_screen.dart';
import '../more/more_screen.dart';

class _Tab {
  const _Tab(this.screen, this.item);
  final Widget screen;
  final BottomNavigationBarItem item;
}

/// Root shell hosting the bottom navigation:
/// Dashboard · Planning · Books (optional module) · Stats · More.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final modules = ref.watch(enabledModulesProvider);

    final tabs = <_Tab>[
      const _Tab(
        DashboardScreen(),
        BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), activeIcon: Icon(Icons.dashboard), label: 'Dashboard'),
      ),
      const _Tab(
        ScheduleScreen(),
        BottomNavigationBarItem(icon: Icon(Icons.calendar_today_outlined), activeIcon: Icon(Icons.calendar_today), label: 'Planning'),
      ),
      if (modules.contains(AppModule.books))
        const _Tab(
          BooksScreen(),
          BottomNavigationBarItem(icon: Icon(Icons.menu_book_outlined), activeIcon: Icon(Icons.menu_book), label: 'Books'),
        ),
      const _Tab(
        ComingSoon(title: 'Stats', icon: Icons.bar_chart_outlined),
        BottomNavigationBarItem(icon: Icon(Icons.bar_chart_outlined), activeIcon: Icon(Icons.bar_chart), label: 'Stats'),
      ),
      const _Tab(
        MoreScreen(),
        BottomNavigationBarItem(icon: Icon(Icons.more_horiz), label: 'More'),
      ),
    ];

    // The number of tabs changes when Books is switched on/off.
    final index = _index.clamp(0, tabs.length - 1);

    return Scaffold(
      body: IndexedStack(index: index, children: [for (final t in tabs) t.screen]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        onTap: (value) => setState(() => _index = value),
        items: [for (final t in tabs) t.item],
      ),
    );
  }
}
