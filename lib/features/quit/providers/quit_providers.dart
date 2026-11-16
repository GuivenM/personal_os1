import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/quit_model.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/notification_service.dart';

/// All quit trackers. Every (re)load also re-registers the milestone
/// notifications, so they always match what the API says.
class QuitListNotifier extends StateNotifier<AsyncValue<List<QuitTracker>>> {
  QuitListNotifier(this._ref) : super(const AsyncValue.loading()) {
    load();
  }

  final Ref _ref;

  Future<void> load() async {
    try {
      final list = await _ref.read(quitApiProvider).list();
      state = AsyncValue.data(list);
      NotificationService.instance.scheduleQuitMilestones(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> add({required String name, double? dailyCost, int daysAlready = 0}) async {
    String? quitAt;
    if (daysAlready > 0) {
      final d = DateTime.now().subtract(Duration(days: daysAlready));
      String two(int n) => n.toString().padLeft(2, '0');
      quitAt = '${d.year}-${two(d.month)}-${two(d.day)}';
    }
    await _ref.read(quitApiProvider).create(name: name, dailyCost: dailyCost, quitAt: quitAt);
    await load();
  }

  Future<void> setActive(int id, bool active) async {
    await _ref.read(quitApiProvider).update(id, active: active);
    await load();
  }

  Future<void> remove(int id) async {
    await _ref.read(quitApiProvider).delete(id);
    await load();
  }
}

final quitListProvider = StateNotifierProvider.autoDispose<QuitListNotifier, AsyncValue<List<QuitTracker>>>((ref) {
  return QuitListNotifier(ref);
});

/// One tracker with its recent logs.
final quitDetailProvider = FutureProvider.autoDispose.family<QuitTracker, int>((ref, id) {
  return ref.read(quitApiProvider).get(id);
});
