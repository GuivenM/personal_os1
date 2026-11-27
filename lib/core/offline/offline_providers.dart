import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/dashboard/dashboard_screen.dart' show dashboardProvider;
import '../../features/schedule/providers/schedule_providers.dart' show todayScheduleProvider;
import '../../features/stats/stats_screen.dart' show scheduleStatsProvider;
import '../services/auth_service.dart';
import 'offline_sync.dart';

final offlineSyncProvider = Provider<OfflineSync>((ref) {
  return OfflineSync(ref.watch(scheduleApiProvider), ref.watch(storageServiceProvider));
});

class OfflineStatus {
  const OfflineStatus({this.offline = false, this.pending = 0});

  /// The last request couldn't reach the server: screens show saved data.
  final bool offline;

  /// Changes made on this phone that the server doesn't know yet.
  final int pending;

  OfflineStatus copyWith({bool? offline, int? pending}) =>
      OfflineStatus(offline: offline ?? this.offline, pending: pending ?? this.pending);
}

class OfflineStatusNotifier extends StateNotifier<OfflineStatus> {
  OfflineStatusNotifier(this._ref) : super(const OfflineStatus());

  final Ref _ref;

  void setOffline(bool value) {
    if (state.offline != value) state = state.copyWith(offline: value);
  }

  Future<void> refreshPending() async {
    final count = (await _ref.read(offlineSyncProvider).pending()).length;
    if (state.pending != count) state = state.copyWith(pending: count);
  }

  /// Sends what was saved offline. Screens reload when something went through.
  Future<void> syncNow() async {
    final result = await _ref.read(offlineSyncProvider).flush();
    if (state.pending != result.remaining) state = state.copyWith(pending: result.remaining);
    if (result.sent > 0) {
      _ref.invalidate(todayScheduleProvider);
      _ref.invalidate(dashboardProvider);
      _ref.invalidate(scheduleStatsProvider);
    }
  }
}

final offlineStatusProvider = StateNotifierProvider<OfflineStatusNotifier, OfflineStatus>((ref) {
  return OfflineStatusNotifier(ref);
});
