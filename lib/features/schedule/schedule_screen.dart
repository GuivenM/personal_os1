import 'package:flutter/material.dart' hide Text;

import 'tabs/edit_tab.dart';
import 'tabs/history_tab.dart';
import 'tabs/today_tab.dart';
import 'tabs/week_tab.dart';
import '../../core/i18n/text.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Planning'),
          bottom: const TabBar(
            isScrollable: false,
            tabs: [
              Tab(child: Text('Today')),
              Tab(child: Text('Week')),
              Tab(child: Text('History')),
              Tab(child: Text('Edit')),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            TodayTab(),
            WeekTab(),
            HistoryTab(),
            EditTab(),
          ],
        ),
      ),
    );
  }
}
