import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../offline/transport.dart';

/// Enveloppe autour de flutter_secure_storage.
///
/// Toute la persistance locale sensible (token JWT, PIN haché, réglages de
/// verrouillage) passe par ce service, pour garder un point d'entrée unique
/// et facilement substituable dans les tests.
class StorageService implements CacheStore {
  StorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  static const _tokenKey = 'auth_token';
  static const _usernameKey = 'auth_username';
  static const _serverUrlKey = 'server_url';
  static const _accountSeenKey = 'account_seen';
  static const _onboardingPendingKey = 'onboarding_pending';
  static const _languagePrefKey = 'app_language_pref';
  static const _languageResolvedKey = 'app_language_resolved';

  // Verrouillage par PIN / empreinte
  static const _pinHashKey = 'lock_pin_hash';
  static const _pinSaltKey = 'lock_pin_salt';
  static const _failedAttemptsKey = 'lock_failed_attempts';
  static const _blockedUntilKey = 'lock_blocked_until_ms';
  static const _biometricKey = 'lock_biometric_enabled';
  static const _setupPromptedKey = 'lock_setup_prompted';

  // Félicitations de streak (voir streak_milestones.dart)
  static const _lastStreakKey = 'streak_last_seen';
  static const _pendingCelebrationKey = 'streak_pending_celebration';

  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
    await markAccountSeen();
  }

  /// True once an account has been used on this device. Survives logout, so
  /// the very first launch opens on sign-up and later launches on log-in.
  Future<bool> readAccountSeen() async => (await _storage.read(key: _accountSeenKey)) == '1';

  Future<void> markAccountSeen() => _storage.write(key: _accountSeenKey, value: '1');

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> deleteToken() => _storage.delete(key: _tokenKey);

  Future<void> saveUsername(String username) =>
      _storage.write(key: _usernameKey, value: username);

  Future<String?> readUsername() => _storage.read(key: _usernameKey);

  // --- PIN ---------------------------------------------------------------

  Future<String?> readPinHash() => _storage.read(key: _pinHashKey);

  Future<String?> readPinSalt() => _storage.read(key: _pinSaltKey);

  /// Stores a new PIN hash and resets the failed-attempt counters.
  Future<void> savePin({required String hash, required String salt}) async {
    await _storage.write(key: _pinHashKey, value: hash);
    await _storage.write(key: _pinSaltKey, value: salt);
    await resetFailedAttempts();
  }

  /// Removes the PIN and everything that depends on it.
  Future<void> deletePin() async {
    await _storage.delete(key: _pinHashKey);
    await _storage.delete(key: _pinSaltKey);
    await _storage.delete(key: _biometricKey);
    await resetFailedAttempts();
  }

  Future<int> readFailedAttempts() async =>
      int.tryParse(await _storage.read(key: _failedAttemptsKey) ?? '') ?? 0;

  Future<void> saveFailedAttempts(int value) =>
      _storage.write(key: _failedAttemptsKey, value: value.toString());

  Future<int?> readBlockedUntilMs() async =>
      int.tryParse(await _storage.read(key: _blockedUntilKey) ?? '');

  Future<void> saveBlockedUntilMs(int value) =>
      _storage.write(key: _blockedUntilKey, value: value.toString());

  Future<void> resetFailedAttempts() async {
    await _storage.delete(key: _failedAttemptsKey);
    await _storage.delete(key: _blockedUntilKey);
  }

  Future<bool> readBiometricEnabled() async =>
      (await _storage.read(key: _biometricKey)) == 'true';

  Future<void> saveBiometricEnabled(bool value) =>
      _storage.write(key: _biometricKey, value: value.toString());

  /// Whether the "set a PIN?" first-run screen has already been shown/skipped.
  Future<bool> readSetupPrompted() async =>
      (await _storage.read(key: _setupPromptedKey)) == 'true';

  Future<void> saveSetupPrompted(bool value) =>
      _storage.write(key: _setupPromptedKey, value: value.toString());

  // --- Streak milestones ---------------------------------------------------

  /// Last streak value we looked at (null = never checked on this install).
  Future<int?> readLastStreak() async => int.tryParse(await _storage.read(key: _lastStreakKey) ?? '');

  Future<void> saveLastStreak(int value) => _storage.write(key: _lastStreakKey, value: value.toString());

  /// A milestone reached while the app was closed (celebrated by notification
  /// only): the in-app celebration is shown the next time the app opens.
  Future<void> savePendingCelebration(int streak) =>
      _storage.write(key: _pendingCelebrationKey, value: streak.toString());

  /// Reads and clears the pending in-app celebration, if any.
  Future<int?> takePendingCelebration() async {
    final value = int.tryParse(await _storage.read(key: _pendingCelebrationKey) ?? '');
    if (value != null) await _storage.delete(key: _pendingCelebrationKey);
    return value;
  }

  /// Efface toutes les données stockées (logout complet, PIN compris).
  /// Wipes everything except the server address: logging out must not make
  /// the user type the server URL again.
  Future<void> clearAll() async {
    final server = await readServerUrl();
    final accountSeen = await readAccountSeen();
    final languagePref = await readLanguagePreference();
    final languageResolved = await readResolvedLanguage();
    await _storage.deleteAll();
    if (server != null) await saveServerUrl(server);
    if (accountSeen) await markAccountSeen();
    if (languagePref != null) await saveLanguagePreference(languagePref);
    if (languageResolved != null) await saveResolvedLanguage(languageResolved);
  }

  // --- Offline cache ------------------------------------------------------

  /// Last server answers (today's blocks, week template, dashboard) and the
  /// queue of changes made offline. Wiped on logout with the rest.
  @override
  Future<String?> readCache(String key) => _storage.read(key: 'cache_$key');

  @override
  Future<void> writeCache(String key, String? value) async {
    if (value == null) {
      await _storage.delete(key: 'cache_$key');
    } else {
      await _storage.write(key: 'cache_$key', value: value);
    }
  }

  // --- Onboarding ---------------------------------------------------------

  /// True right after sign-up, until the welcome screens are finished or skipped.
  Future<bool> readOnboardingPending() async => (await _storage.read(key: _onboardingPendingKey)) == '1';

  Future<void> saveOnboardingPending(bool pending) async {
    if (pending) {
      await _storage.write(key: _onboardingPendingKey, value: '1');
    } else {
      await _storage.delete(key: _onboardingPendingKey);
    }
  }

  // --- Language -----------------------------------------------------------

  /// 'en' / 'fr', or null = follow the phone.
  Future<String?> readLanguagePreference() => _storage.read(key: _languagePrefKey);

  Future<void> saveLanguagePreference(String? code) async {
    if (code == null) {
      await _storage.delete(key: _languagePrefKey);
    } else {
      await _storage.write(key: _languagePrefKey, value: code);
    }
  }

  /// The language actually in use. The notification isolate can't ask the OS
  /// for it reliably, so the app keeps it here.
  Future<String?> readResolvedLanguage() => _storage.read(key: _languageResolvedKey);

  Future<void> saveResolvedLanguage(String code) => _storage.write(key: _languageResolvedKey, value: code);

  // --- Server -------------------------------------------------------------

  /// Custom API base URL chosen on the login screen (null = built-in default).
  Future<String?> readServerUrl() => _storage.read(key: _serverUrlKey);

  Future<void> saveServerUrl(String url) => _storage.write(key: _serverUrlKey, value: url);

  Future<void> deleteServerUrl() => _storage.delete(key: _serverUrlKey);
}
