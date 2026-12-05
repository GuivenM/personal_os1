import 'package:flutter/material.dart';

/// Optional parts of the app a user can switch on or off.
/// Dashboard, Planning, Stats, the monthly recap and settings are core and
/// always available.
///
/// Ids must match `Helpers\Modules::ALL` in the API.
///
/// Only [catalog] is offered (sign-up, welcome tour, More → Choose modules).
/// The other modules are retired: their screens and data stay in the code, so
/// bringing one back is a one-word change (`available: true`), but nobody can
/// reach them from the app today.
enum AppModule {
  books(
    'Books',
    'Reading list and progress',
    Icons.menu_book_outlined,
    pitch: 'Finish more books. Keep every line that moves you.',
    color: Color(0xFF6C5CE7),
    onByDefaultAtSignup: true,
  ),
  journal(
    'Journal',
    'Daily notes and reflection',
    Icons.edit_note_outlined,
    pitch: 'Empty your head onto the page, a few minutes a day.',
    color: Color(0xFFF59E0B),
    onByDefaultAtSignup: true,
  ),
  vision(
    'Vision & Goals',
    'Where you are heading',
    Icons.flag_outlined,
    pitch: 'Know where you are heading, and check you are still on the road.',
    color: Color(0xFF14B8A6),
    onByDefaultAtSignup: true,
  ),
  learning('Learning', 'Track study sessions', Icons.school_outlined, available: false),
  music('Music', 'Practice and listening sessions', Icons.music_note_outlined, available: false),
  health('Health', 'Sleep, exercise and food check-ins', Icons.favorite_outline, available: false),
  quit(
    'Quit tracker',
    'Days without a habit you want to stop',
    Icons.shield_outlined,
    pitch: 'Count the days you have won, one clean streak at a time.',
    color: Color(0xFF22C55E),
    onByDefaultAtSignup: true,
  ),
  spiritual('Spiritual', 'Daily practices and reflection', Icons.self_improvement_outlined, available: false);

  const AppModule(
    this.label,
    this.description,
    this.icon, {
    this.pitch = '',
    this.color = const Color(0xFF6C5CE7),
    this.available = true,
    this.onByDefaultAtSignup = false,
  });

  final String label;
  final String description;
  final IconData icon;

  /// One punchy line shown on the module's card when picking modules.
  /// Empty = fall back to [description].
  final String pitch;

  /// Accent colour of the module's card.
  final Color color;

  /// False for retired modules: hidden everywhere, whatever the user's saved choice.
  final bool available;

  /// Pre-ticked in the sign-up picker.
  final bool onByDefaultAtSignup;

  String get id => name;

  /// What users can choose from, in display order.
  static final List<AppModule> catalog = [
    for (final m in AppModule.values)
      if (m.available) m,
  ];

  static AppModule? fromId(String id) {
    for (final m in AppModule.values) {
      if (m.name == id) return m;
    }
    return null;
  }
}
