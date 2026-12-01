import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/i18n/i18n.dart';
import 'package:personal_os/core/models/book_phases_model.dart';

void main() {
  final shelves = BookPhases.fromJson({
    'label': 'Shelf',
    'next': 9,
    'phases': [
      {'key': 4, 'name': 'Fiction'},
      {'key': 7, 'name': 'Essays'},
    ],
  });

  test('fallback is the seven original phases', () {
    final legacy = BookPhases.fallback();
    expect(legacy.phases.length, 7);
    expect(legacy.heading(3), 'Phase 3 · Building yourself');
  });

  test('heading uses the word and the position, not the key', () {
    expect(shelves.heading(7), 'Shelf 2 · Essays');
    expect(shelves.heading(4), 'Shelf 1 · Fiction');
  });

  test('empty word shows the name only', () {
    final bare = BookPhases.fromJson({
      'label': '',
      'phases': [
        {'key': 1, 'name': 'Fiction'},
      ],
    });
    expect(bare.heading(1), 'Fiction');
  });

  test('deleted or unknown groups are unsorted', () {
    expect(shelves.heading(3), 'Unsorted');
    expect(shelves.heading(BookPhases.unsortedKey), 'Unsorted');
    expect(shelves.contains(7), isTrue);
    expect(shelves.contains(5), isFalse);
  });

  test('French keeps custom names and translates the defaults', () {
    I18n.configureResolved('fr');
    expect(I18n.translate(BookPhases.fallback().heading(3)), 'Phase 3 · Se construire');
    expect(I18n.translate(shelves.heading(7)), 'Shelf 2 · Essays');
    expect(I18n.translate(shelves.heading(0)), 'Sans catégorie');
  });
}
