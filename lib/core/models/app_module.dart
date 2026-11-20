import 'package:flutter/material.dart';

/// Optional parts of the app a user can switch on or off.
/// Dashboard, Planning and settings are core and always available.
///
/// Ids must match `Helpers\Modules::ALL` in the API.
enum AppModule {
  books('Books', 'Reading list and progress', Icons.menu_book_outlined, false),
  journal('Journal', 'Daily notes and reflection', Icons.edit_note_outlined, true),
  vision('Vision & Goals', 'Where you are heading', Icons.flag_outlined, false),
  learning('Learning', 'Track study sessions', Icons.school_outlined, false),
  music('Music', 'Practice and listening sessions', Icons.music_note_outlined, false),
  health('Health', 'Sleep, exercise and food check-ins', Icons.favorite_outline, true),
  quit('Quit tracker', 'Days without a habit you want to stop', Icons.shield_outlined, true),
  spiritual('Spiritual', 'Daily practices and reflection', Icons.self_improvement_outlined, false),
  recap('Monthly AI recap', 'A written review of your month', Icons.auto_awesome_outlined, false);

  const AppModule(this.label, this.description, this.icon, this.onByDefaultAtSignup);

  final String label;
  final String description;
  final IconData icon;

  /// Pre-ticked in the sign-up picker.
  final bool onByDefaultAtSignup;

  String get id => name;

  static AppModule? fromId(String id) {
    for (final m in AppModule.values) {
      if (m.name == id) return m;
    }
    return null;
  }
}
