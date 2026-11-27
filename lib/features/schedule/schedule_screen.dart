import 'package:flutter/material.dart' hide Text;

import 'tabs/edit_tab.dart';
import 'tabs/history_tab.dart';
import 'tabs/today_tab.dart';
import 'tabs/week_tab.dart';
import 'widgets/import_hint.dart';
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
        body: Builder(
          builder: (context) => Column(
            children: [
              // `Edit` is the last tab: that is where the Import button lives.
              ImportHint(onShowMe: () => DefaultTabController.of(context).animateTo(3)),
              const Expanded(
                child: TabBarView(
                  children: [
                    TodayTab(),
                    WeekTab(),
                    HistoryTab(),
                    EditTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
