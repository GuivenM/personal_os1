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
  books('Books', 'Reading list and progress', Icons.menu_book_outlined, onByDefaultAtSignup: true),
  journal('Journal', 'Daily notes and reflection', Icons.edit_note_outlined, onByDefaultAtSignup: true),
  vision('Vision & Goals', 'Where you are heading', Icons.flag_outlined, onByDefaultAtSignup: true),
  learning('Learning', 'Track study sessions', Icons.school_outlined, available: false),
  music('Music', 'Practice and listening sessions', Icons.music_note_outlined, available: false),
  health('Health', 'Sleep, exercise and food check-ins', Icons.favorite_outline, available: false),
  quit('Quit tracker', 'Days without a habit you want to stop', Icons.shield_outlined, onByDefaultAtSignup: true),
  spiritual('Spiritual', 'Daily practices and reflection', Icons.self_improvement_outlined, available: false);

  const AppModule(
    this.label,
    this.description,
    this.icon, {
    this.available = true,
    this.onByDefaultAtSignup = false,
  });

  final String label;
  final String description;
  final IconData icon;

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
