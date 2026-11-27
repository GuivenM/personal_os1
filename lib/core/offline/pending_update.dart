import 'dart:convert';

import '../models/schedule_block_model.dart';
import '../models/schedule_model.dart';

/// "Mark this block with this status", saved on the phone while offline and
/// sent to the server later. Only the latest status per block and day matters.
class PendingBlockUpdate {
  const PendingBlockUpdate({
    required this.date,
    required this.blockId,
    required this.status,
    required this.queuedAt,
  });

  /// Day the block belongs to, `YYYY-MM-DD`, on the user's clock.
  final String date;
  final int blockId;
  final String status;

  /// Milliseconds since epoch when it was queued.
  final int queuedAt;

  String get key => '$date|$blockId|$queuedAt';

  Map<String, dynamic> toJson() => {'date': date, 'block_id': blockId, 'status': status, 'queued_at': queuedAt};

  factory PendingBlockUpdate.fromJson(Map<String, dynamic> json) {
    return PendingBlockUpdate(
      date: json['date'] as String,
      blockId: (json['block_id'] as num).toInt(),
      status: json['status'] as String,
      queuedAt: (json['queued_at'] as num?)?.toInt() ?? 0,
    );
  }
}

String dateKey(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}

List<PendingBlockUpdate> decodePending(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final list = jsonDecode(raw) as List<dynamic>;
    return [for (final e in list) PendingBlockUpdate.fromJson(Map<String, dynamic>.from(e as Map))];
  } catch (_) {
    return const [];
  }
}

String encodePending(List<PendingBlockUpdate> updates) => jsonEncode([for (final u in updates) u.toJson()]);

/// Adds [update]; an older update for the same block and day is replaced.
List<PendingBlockUpdate> mergePending(List<PendingBlockUpdate> list, PendingBlockUpdate update) {
  return [
    for (final u in list)
      if (!(u.date == update.date && u.blockId == update.blockId)) u,
    update,
  ];
}

/// Shows the queued statuses on top of [day], so the screen already reflects
/// what the user did offline.
ScheduleDayResponse overlayPending(ScheduleDayResponse day, List<PendingBlockUpdate> pending) {
  final mine = {
    for (final u in pending)
      if (u.date == day.date) u.blockId: u.status,
  };
  if (mine.isEmpty) return day;
  return day.copyWith(
    blocks: [
      for (final b in day.blocks) mine.containsKey(b.blockId) ? b.copyWith(status: mine[b.blockId]) : b,
    ],
  );
}

/// Today's blocks built from the saved weekly template (no log yet, all pending).
/// Used when the app is opened offline for the first time that day.
ScheduleDayResponse? dayFromWeek(WeekScheduleResponse week, DateTime today) {
  final dow = today.weekday - 1; // 0 = Monday
  for (final d in week.days) {
    if (d.dayOfWeek == dow) {
      return ScheduleDayResponse(date: dateKey(today), dayOfWeek: dow, blocks: d.blocks);
    }
  }
  return null;
}

/// Recomputes which block is "current" from the device clock (a cached answer
/// from the server would be stale).
ScheduleDayResponse markCurrent(ScheduleDayResponse day, DateTime now) {
  int? minutes(String t) {
    final p = t.split(':');
    if (p.length < 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    return (h == null || m == null) ? null : h * 60 + m;
  }

  final nowMin = now.hour * 60 + now.minute;
  return day.copyWith(
    blocks: [
      for (final b in day.blocks)
        b.copyWith(
          isCurrent: () {
            final s = minutes(b.timeStart);
            final e = minutes(b.timeEnd);
            return s != null && e != null && nowMin >= s && nowMin < e;
          }(),
        ),
    ],
  );
}
