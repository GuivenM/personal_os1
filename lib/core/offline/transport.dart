import '../models/schedule_model.dart';

/// What the offline queue needs from the schedule API (kept tiny so it can
/// be tested without a network).
abstract class ScheduleTransport {
  Future<ScheduleDayResponse> getSchedule({String? date});
  Future<void> initDay({String? date});
  Future<void> updateBlockStatus({required int logId, required String status});
}

/// A small persistent key/value store (the app's secure storage).
abstract class CacheStore {
  Future<String?> readCache(String key);

  /// Writing `null` removes the key.
  Future<void> writeCache(String key, String? value);
}
