import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/api/api_client.dart';
import 'package:personal_os/core/models/schedule_block_model.dart';
import 'package:personal_os/core/models/schedule_model.dart';
import 'package:personal_os/core/offline/offline_sync.dart';
import 'package:personal_os/core/offline/pending_update.dart';
import 'package:personal_os/core/offline/transport.dart';

void check(String name, bool condition) =>
    expect(condition, isTrue, reason: name);

class MemStore implements CacheStore {
  final Map<String, String> data = {};
  @override
  Future<String?> readCache(String key) async => data[key];
  @override
  Future<void> writeCache(String key, String? value) async {
    value == null ? data.remove(key) : data[key] = value;
  }
}

ScheduleBlock block(int id, {int? logId, String status = 'pending'}) =>
    ScheduleBlock(
      blockId: id,
      name: 'B$id',
      description: '',
      timeStart: '0$id:00:00',
      timeEnd: '0$id:30:00',
      orderIndex: id,
      logId: logId,
      status: status,
      isCurrent: false,
    );

class FakeApi implements ScheduleTransport {
  bool offline = false;
  int? failStatus;
  bool initialized = false;
  final Set<int> existing = {1, 2};
  final List<String> calls = [];
  void Function()? onUpdate;
  void _guard() {
    if (offline) throw ApiException('offline');
    if (failStatus != null) throw ApiException('boom', statusCode: failStatus);
  }

  @override
  Future<ScheduleDayResponse> getSchedule({String? date}) async {
    _guard();
    calls.add('get');
    return ScheduleDayResponse(
      date: date ?? '',
      dayOfWeek: 0,
      blocks: [
        for (final id in existing)
          block(id, logId: initialized ? 100 + id : null),
      ],
    );
  }

  @override
  Future<void> initDay({String? date}) async {
    _guard();
    calls.add('init');
    initialized = true;
  }

  @override
  Future<void> updateBlockStatus({
    required int logId,
    required String status,
  }) async {
    _guard();
    calls.add('put:$logId:$status');
    onUpdate?.call();
  }
}

PendingBlockUpdate up(
  int block,
  String status, {
  String date = '2026-11-18',
  int at = 1,
}) => PendingBlockUpdate(
  date: date,
  blockId: block,
  status: status,
  queuedAt: at,
);

void main() {
  test('offline queue: merge, overlay, template fallback, flush', () async {
    var q = mergePending([], up(1, 'done'));
    q = mergePending(q, up(2, 'done'));
    q = mergePending(q, up(1, 'skipped', at: 2));
    check(
      'merge keeps only the latest status per block and day',
      q.length == 2 && q.firstWhere((u) => u.blockId == 1).status == 'skipped',
    );
    check(
      'same block on another day is kept',
      mergePending(q, up(1, 'done', date: '2026-11-19')).length == 3,
    );
    check(
      'encode/decode round trip',
      decodePending(encodePending(q)).map((u) => u.key).toList().join() ==
          q.map((u) => u.key).toList().join(),
    );
    check(
      'decoding garbage gives an empty queue',
      decodePending('not json').isEmpty && decodePending(null).isEmpty,
    );

    final day = ScheduleDayResponse(
      date: '2026-11-18',
      dayOfWeek: 2,
      blocks: [block(1), block(2)],
    );
    final shown = overlayPending(day, [
      up(1, 'done'),
      up(2, 'done', date: '2026-11-17'),
    ]);
    check(
      'overlay applies only to the same day',
      shown.blocks[0].status == 'done' && shown.blocks[1].status == 'pending',
    );

    final week = WeekScheduleResponse(
      templateId: 1,
      days: [
        WeekDay(
          dayOfWeek: 2,
          dayName: 'Mercredi',
          blocks: [block(1), block(2)],
        ),
        WeekDay(dayOfWeek: 3, dayName: 'Jeudi', blocks: [block(5)]),
      ],
    );
    final wed = DateTime(2026, 11, 18);
    final fromWeek = dayFromWeek(week, wed);
    check(
      'today is built from the weekly template (Wednesday = 2)',
      fromWeek != null &&
          fromWeek.date == '2026-11-18' &&
          fromWeek.blocks.length == 2,
    );
    check(
      'no template for that weekday gives null',
      dayFromWeek(week, DateTime(2026, 11, 15)) == null,
    );
    final cur = markCurrent(day, DateTime(2026, 11, 18, 1, 10));
    check(
      'current block follows the device clock',
      cur.blocks[0].isCurrent && !cur.blocks[1].isCurrent,
    );

    var api = FakeApi();
    var store = MemStore();
    var sync = OfflineSync(api, store);
    await sync.enqueue(up(1, 'done'));
    await sync.enqueue(up(2, 'done', at: 2));
    api.offline = true;
    var r = await sync.flush();
    check(
      'offline: nothing is sent and nothing is lost',
      r.sent == 0 && r.remaining == 2 && (await sync.pending()).length == 2,
    );

    api.offline = false;
    r = await sync.flush();
    check(
      'back online: day initialised once, both updates sent, queue emptied',
      r.sent == 2 &&
          r.remaining == 0 &&
          (await sync.pending()).isEmpty &&
          api.calls.where((c) => c == 'init').length == 1 &&
          api.calls.contains('put:101:done') &&
          api.calls.contains('put:102:done'),
    );
    check(
      'empty queue is removed from storage',
      store.data[OfflineSync.pendingKey] == null,
    );

    api = FakeApi();
    store = MemStore();
    sync = OfflineSync(api, store);
    await sync.enqueue(up(9, 'done'));
    r = await sync.flush();
    check(
      'update for a deleted block is dropped, not retried forever',
      r.sent == 0 && r.remaining == 0,
    );

    api = FakeApi();
    store = MemStore();
    sync = OfflineSync(api, store);
    await sync.enqueue(up(1, 'done'));
    api.failStatus = 500;
    r = await sync.flush();
    check('server error (5xx) keeps the update queued', r.remaining == 1);
    api.failStatus = 422;
    r = await sync.flush();
    check(
      'refused for good (4xx) drops the update',
      r.remaining == 0 && r.sent == 0,
    );

    api = FakeApi();
    store = MemStore();
    sync = OfflineSync(api, store);
    await sync.enqueue(up(1, 'done'));
    api.onUpdate = () {
      store.data[OfflineSync.pendingKey] = encodePending(
        mergePending(
          decodePending(store.data[OfflineSync.pendingKey]),
          up(2, 'done', at: 7),
        ),
      );
    };
    r = await sync.flush();
    check(
      'an update queued while sending is kept for the next round',
      r.sent == 1 &&
          r.remaining == 1 &&
          (await sync.pending()).single.blockId == 2,
    );

    check(
      'network error is retryable',
      ApiException('x').isRetryable && ApiException('x').isNetworkError,
    );
    check(
      '5xx retryable, 4xx not, 401 not',
      ApiException('x', statusCode: 503).isRetryable &&
          !ApiException('x', statusCode: 404).isRetryable &&
          !ApiException('x', statusCode: 401).isRetryable,
    );
  });
}
