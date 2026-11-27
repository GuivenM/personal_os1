import '../api/api_client.dart';
import 'pending_update.dart';
import 'transport.dart';

class FlushResult {
  const FlushResult({required this.sent, required this.remaining});

  /// Updates the server accepted.
  final int sent;

  /// Updates still waiting (no connection yet).
  final int remaining;
}

/// Local queue of block updates made while offline, and the code that sends
/// them. No Riverpod and no UI, so the notification isolate can use it too.
class OfflineSync {
  OfflineSync(this._api, this._store);

  final ScheduleTransport _api;
  final CacheStore _store;

  static const String pendingKey = 'pending_block_updates';

  static Future<FlushResult>? _inFlight; // one flush at a time, app-wide

  Future<List<PendingBlockUpdate>> pending() async => decodePending(await _store.readCache(pendingKey));

  Future<void> enqueue(PendingBlockUpdate update) async {
    await _store.writeCache(pendingKey, encodePending(mergePending(await pending(), update)));
  }

  /// Sends one update. Returns false when the block no longer exists (it was
  /// deleted from the schedule): there is nothing left to update.
  /// Throws [ApiException] when the server can't be reached.
  Future<bool> push(PendingBlockUpdate update) async {
    var day = await _api.getSchedule(date: update.date);
    var matches = day.blocks.where((b) => b.blockId == update.blockId).toList();
    if (matches.isEmpty) return false;

    // No log_id yet: the day hasn't been initialised on the server.
    if (matches.first.logId == null) {
      await _api.initDay(date: update.date);
      day = await _api.getSchedule(date: update.date);
      matches = day.blocks.where((b) => b.blockId == update.blockId).toList();
      if (matches.isEmpty || matches.first.logId == null) return false;
    }

    await _api.updateBlockStatus(logId: matches.first.logId!, status: update.status);
    return true;
  }

  /// Sends the queue in order. Never throws: on a connection problem the
  /// remaining updates simply stay queued for the next attempt.
  Future<FlushResult> flush() {
    return _inFlight ??= _flush().whenComplete(() => _inFlight = null);
  }

  Future<FlushResult> _flush() async {
    try {
      final queue = await pending();
      if (queue.isEmpty) return const FlushResult(sent: 0, remaining: 0);

      final processed = <String>{};
      var sent = 0;
      for (final update in queue) {
        try {
          if (await push(update)) sent++;
          processed.add(update.key); // sent, or its block no longer exists
        } on ApiException catch (e) {
          if (e.isRetryable) break; // offline / server down: keep the rest queued
          processed.add(update.key); // refused for good (e.g. 4xx): drop it
        } catch (_) {
          break; // unexpected: keep it, never lose the user's action
        }
      }

      // Re-read: something may have been queued while we were sending.
      final left = [for (final u in await pending()) if (!processed.contains(u.key)) u];
      await _store.writeCache(pendingKey, left.isEmpty ? null : encodePending(left));
      return FlushResult(sent: sent, remaining: left.length);
    } catch (_) {
      return const FlushResult(sent: 0, remaining: 0);
    }
  }
}
