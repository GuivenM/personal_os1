import '../utils/json_parsing.dart';

/// A single schedule block, either as a template entry (`log_id == null`)
/// or as today's log entry (`log_id` set, `status` reflects the day).
class ScheduleBlock {
  const ScheduleBlock({
    required this.blockId,
    required this.name,
    required this.description,
    required this.timeStart,
    required this.timeEnd,
    required this.orderIndex,
    required this.logId,
    required this.status,
    required this.isCurrent,
  });

  final int blockId;
  final String name;
  final String description;
  final String timeStart;
  final String timeEnd;
  final int orderIndex;
  final int? logId;
  final String status; // done | partial | skipped | pending
  final bool isCurrent;

  factory ScheduleBlock.fromJson(Map<String, dynamic> json) {
    return ScheduleBlock(
      blockId: asInt(json['block_id']),
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      timeStart: json['time_start'] as String? ?? '',
      timeEnd: json['time_end'] as String? ?? '',
      orderIndex: asInt(json['order_index']),
      logId: asIntOrNull(json['log_id']),
      status: json['status'] as String? ?? 'pending',
      isCurrent: json['is_current'] as bool? ?? false,
    );
  }

  ScheduleBlock copyWith({
    int? blockId,
    String? name,
    String? description,
    String? timeStart,
    String? timeEnd,
    int? orderIndex,
    int? logId,
    String? status,
    bool? isCurrent,
  }) {
    return ScheduleBlock(
      blockId: blockId ?? this.blockId,
      name: name ?? this.name,
      description: description ?? this.description,
      timeStart: timeStart ?? this.timeStart,
      timeEnd: timeEnd ?? this.timeEnd,
      orderIndex: orderIndex ?? this.orderIndex,
      logId: logId ?? this.logId,
      status: status ?? this.status,
      isCurrent: isCurrent ?? this.isCurrent,
    );
  }

  /// Orders blocks by start time (HH:mm or HH:mm:ss), then by orderIndex.
  static int compareByStart(ScheduleBlock a, ScheduleBlock b) {
    int minutes(String t) {
      final p = t.split(':');
      final h = p.isNotEmpty ? int.tryParse(p[0]) : null;
      final m = p.length > 1 ? int.tryParse(p[1]) : null;
      return (h ?? 0) * 60 + (m ?? 0);
    }

    final byTime = minutes(a.timeStart).compareTo(minutes(b.timeStart));
    return byTime != 0 ? byTime : a.orderIndex.compareTo(b.orderIndex);
  }

  static int _toMinutes(String t) {
    final p = t.split(':');
    final h = p.isNotEmpty ? int.tryParse(p[0]) : null;
    final m = p.length > 1 ? int.tryParse(p[1]) : null;
    return (h ?? 0) * 60 + (m ?? 0);
  }

  static String _toTime(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}:00';

  /// Re-times [newOrder] after a drag and drop. [oldSorted] is the same day's
  /// blocks sorted by start time, before the move. The day still starts at the
  /// same time; every block keeps its own duration and the gap that followed
  /// each position is kept. Returns null if the result would pass midnight.
  static List<ScheduleBlock>? reflow(List<ScheduleBlock> newOrder, List<ScheduleBlock> oldSorted) {
    if (newOrder.isEmpty || oldSorted.length != newOrder.length) return null;
    final gaps = <int>[
      for (var i = 0; i < oldSorted.length - 1; i++)
        (_toMinutes(oldSorted[i + 1].timeStart) - _toMinutes(oldSorted[i].timeEnd))
            .clamp(0, 24 * 60),
    ];
    var cursor = _toMinutes(oldSorted.first.timeStart);
    final result = <ScheduleBlock>[];
    for (var i = 0; i < newOrder.length; i++) {
      final b = newOrder[i];
      final duration = _toMinutes(b.timeEnd) - _toMinutes(b.timeStart);
      final start = cursor;
      final end = start + duration;
      if (end > 24 * 60 - 1) return null;
      result.add(b.copyWith(timeStart: _toTime(start), timeEnd: _toTime(end), orderIndex: i + 1));
      cursor = end + (i < gaps.length ? gaps[i] : 0);
    }
    return result;
  }
}
