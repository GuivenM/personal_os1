import '../utils/json_parsing.dart';
import 'book_model.dart' show bookPhaseNames;

/// One group of books (a "phase", a "shelf", a "level"... the user's choice).
class BookPhase {
  const BookPhase({required this.key, required this.name});

  /// Stable id kept by each book; never reused, even after a deletion.
  final int key;
  final String name;

  factory BookPhase.fromJson(Map<String, dynamic> json) =>
      BookPhase(key: asInt(json['key']), name: json['name'] as String? ?? '');
}

/// The user's own way of grouping books: GET /books/phases.
class BookPhases {
  const BookPhases({required this.label, required this.phases});

  /// The word used for a group ("Phase", "Shelf"...). May be empty: names only.
  final String label;
  final List<BookPhase> phases;

  /// Key of books that belong to no group (or to one that was deleted).
  static const int unsortedKey = 0;

  /// Used while the server's answer is unavailable: the seven original phases.
  factory BookPhases.fallback() => BookPhases(
        label: 'Phase',
        phases: [for (final e in bookPhaseNames.entries) BookPhase(key: e.key, name: e.value)],
      );

  factory BookPhases.fromJson(Map<String, dynamic> json) {
    return BookPhases(
      label: json['label'] as String? ?? 'Phase',
      phases: (json['phases'] as List<dynamic>? ?? const [])
          .map((e) => BookPhase.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  bool contains(int key) => phases.any((p) => p.key == key);

  /// 1-based position of the group in the user's order, or null.
  int? positionOf(int key) {
    final i = phases.indexWhere((p) => p.key == key);
    return i < 0 ? null : i + 1;
  }

  /// "Phase 2 · Building yourself", "Shelf 1 · Fiction", or just the name when
  /// the word is empty. Books outside every group are "Unsorted".
  String heading(int key) {
    final position = positionOf(key);
    if (position == null) return 'Unsorted';
    final name = phases[position - 1].name;
    return label.isEmpty ? name : '$label $position · $name';
  }
}
