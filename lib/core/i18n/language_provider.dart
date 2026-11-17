import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/auth_service.dart';
import '../services/storage_service.dart';
import 'i18n.dart';

/// Reads the saved choice, picks the language and remembers it for the
/// notification isolate. Call once before `runApp`.
Future<void> initLanguage(StorageService storage) async {
  I18n.configure(
    preference: await storage.readLanguagePreference(),
    deviceLanguage: PlatformDispatcher.instance.locale.languageCode,
  );
  await storage.saveResolvedLanguage(I18n.lang);
}

/// Loads the language inside the headless notification isolate.
Future<void> loadResolvedLanguage(StorageService storage) async {
  I18n.configureResolved(await storage.readResolvedLanguage());
}

/// User's language choice: `null` = follow the phone, or 'en' / 'fr'.
class LanguageNotifier extends StateNotifier<String?> {
  LanguageNotifier(this._storage) : super(I18n.preference);

  final StorageService _storage;

  Future<void> choose(String? code) async {
    await _storage.saveLanguagePreference(code);
    I18n.configure(
      preference: code,
      deviceLanguage: PlatformDispatcher.instance.locale.languageCode,
    );
    await _storage.saveResolvedLanguage(I18n.lang);
    state = code; // rebuilds the app (see PersonalOsApp)
  }
}

final languagePreferenceProvider = StateNotifierProvider<LanguageNotifier, String?>((ref) {
  return LanguageNotifier(ref.watch(storageServiceProvider));
});
