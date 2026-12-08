import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/auth_api.dart';
import '../api/books_api.dart';
import '../api/dashboard_api.dart';
import '../api/health_api.dart';
import '../api/journal_api.dart';
import '../api/learning_api.dart';
import '../api/liked_quotes_api.dart';
import '../api/music_api.dart';
import '../api/quit_api.dart';
import '../api/recap_api.dart';
import '../api/schedule_api.dart';
import '../api/spiritual_api.dart';
import '../api/vision_api.dart';
import '../models/user_model.dart';
import '../models/app_module.dart';
import 'device_timezone.dart';
import 'notification_service.dart';
import 'storage_service.dart';

/// --- Core providers -------------------------------------------------

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(storageService: ref.watch(storageServiceProvider));
  ref.onDispose(() {});
  return client;
});

final authApiProvider = Provider<AuthApi>((ref) {
  return AuthApi(ref.watch(apiClientProvider));
});

final dashboardApiProvider = Provider<DashboardApi>((ref) {
  return DashboardApi(ref.watch(apiClientProvider));
});

final scheduleApiProvider = Provider<ScheduleApi>((ref) {
  return ScheduleApi(ref.watch(apiClientProvider));
});

final booksApiProvider = Provider<BooksApi>((ref) {
  return BooksApi(ref.watch(apiClientProvider));
});

final healthApiProvider = Provider<HealthApi>((ref) {
  return HealthApi(ref.watch(apiClientProvider));
});

final journalApiProvider = Provider<JournalApi>((ref) {
  return JournalApi(ref.watch(apiClientProvider));
});

final learningApiProvider = Provider<LearningApi>((ref) {
  return LearningApi(ref.watch(apiClientProvider));
});

final quitApiProvider = Provider<QuitApi>((ref) {
  return QuitApi(ref.watch(apiClientProvider));
});

final musicApiProvider = Provider<MusicApi>((ref) {
  return MusicApi(ref.watch(apiClientProvider));
});

final visionApiProvider = Provider<VisionApi>((ref) {
  return VisionApi(ref.watch(apiClientProvider));
});

final spiritualApiProvider = Provider<SpiritualApi>((ref) {
  return SpiritualApi(ref.watch(apiClientProvider));
});

final recapApiProvider = Provider<RecapApi>((ref) {
  return RecapApi(ref.watch(apiClientProvider));
});

final likedQuotesApiProvider = Provider<LikedQuotesApi>((ref) {
  return LikedQuotesApi(ref.watch(apiClientProvider));
});

/// --- Auth state -------------------------------------------------------

/// `locked` = a session token exists and a PIN is set: the user only has to
/// enter the PIN / fingerprint (see [LockScreen]) instead of the password.
enum AuthStatus { unknown, authenticated, unauthenticated, locked }

class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  final AuthStatus status;
  final User? user;
  final bool isLoading;
  final String? errorMessage;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    User? user,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

/// Holds authentication state, persists the JWT token, and reacts to
/// 401 responses from [ApiClient] by forcing a logout.
class AuthService extends StateNotifier<AuthState> {
  AuthService(this._authApi, this._storage, this._apiClient) : super(const AuthState()) {
    _apiClient.onUnauthorized = _forceLogout;
    restoreSession();
  }

  final AuthApi _authApi;
  final StorageService _storage;
  final ApiClient _apiClient;

  /// Checks for a stored token on app start. Signing in happens ONCE: the
  /// session is only dropped when the server says the token is really invalid
  /// (401). No connection, a slow or failing server never signs you out: the
  /// app opens on the last saved user, like a messaging app.
  Future<void> restoreSession() async {
    final token = await _storage.readToken();
    if (token == null) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }
    await _storage.markAccountSeen(); // accounts from before this flag existed
    // A PIN is set: don't open the app yet, ask for the PIN / fingerprint.
    if ((await _storage.readPinHash()) != null) {
      state = const AuthState(status: AuthStatus.locked);
      return;
    }
    try {
      final user = await _authApi.me();
      await _rememberUser(user);
      state = AuthState(status: AuthStatus.authenticated, user: user);
      _syncTimezone();
      _renewToken();
    } on ApiException catch (e) {
      // 401: the token is really invalid. ApiClient already cleared it and
      // called _forceLogout, so the sign-in screen is showing.
      if (e.statusCode == 401) return;
      state = AuthState(status: AuthStatus.authenticated, user: await _cachedUser());
    } catch (_) {
      state = AuthState(status: AuthStatus.authenticated, user: await _cachedUser());
    }
  }

  /// Called after a correct PIN / fingerprint. Swaps the stored token for a
  /// fresh one (sliding expiration) and opens the app.
  Future<void> unlock() async {
    try {
      final result = await _authApi.refresh();
      await _storage.saveToken(result.token);
      await _rememberUser(result.user);
      state = AuthState(status: AuthStatus.authenticated, user: result.user);
      _syncTimezone();
    } on ApiException catch (e) {
      // 401: the token itself expired. ApiClient already cleared it and
      // called _forceLogout, so the password screen is showing.
      if (e.statusCode == 401) return;
      // Any other error (e.g. offline): the PIN was right, let the user in;
      // a later 401 will still sign them out.
      state = AuthState(status: AuthStatus.authenticated, user: await _cachedUser());
    } catch (_) {
      state = AuthState(status: AuthStatus.authenticated, user: await _cachedUser());
    }
  }

  /// Quietly swaps the token for a new one (valid for another full term), so
  /// anyone who opens the app now and then is never asked to sign in again.
  Future<void> _renewToken() async {
    try {
      final result = await _authApi.refresh();
      await _storage.saveToken(result.token);
    } catch (_) {}
  }

  static const _userCacheKey = 'user';

  /// Keeps the signed-in user on the phone (modules included), so the app can
  /// open offline exactly as it was.
  Future<void> _rememberUser(User user) => _storage.writeCache(_userCacheKey, jsonEncode(user.toJson()));

  Future<User?> _cachedUser() async {
    try {
      final raw = await _storage.readCache(_userCacheKey);
      if (raw == null) return null;
      return User.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return null;
    }
  }

  /// Puts the app back behind the PIN screen (no-op without a PIN).
  Future<void> lock() async {
    if (state.status != AuthStatus.authenticated) return;
    if ((await _storage.readPinHash()) == null) return;
    state = const AuthState(status: AuthStatus.locked);
  }

  Future<void> login({required String username, required String password}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final result = await _authApi.login(username: username, password: password);
      await _storage.saveToken(result.token);
      await _storage.saveUsername(result.user.username);
      await _rememberUser(result.user);
      state = AuthState(status: AuthStatus.authenticated, user: result.user);
      _syncTimezone();
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  /// Modules are NOT asked here any more: they are picked right after sign-up,
  /// on the welcome screens (everything stays on until the user picks).
  Future<void> register({required String email, required String username, required String password}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final result = await _authApi.register(
        email: email,
        username: username,
        password: password,
        timezone: await deviceTimezone(),
      );
      await _storage.saveToken(result.token);
      await _storage.saveUsername(result.user.username);
      await _storage.saveOnboardingPending(true); // welcome screens for new accounts
      await _rememberUser(result.user);
      state = AuthState(status: AuthStatus.authenticated, user: result.user);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await _authApi.logout();
    } catch (_) {
      // Best-effort: we still clear local state even if the network call fails.
    }
    await _storage.clearAll();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  /// Asks the server to delete the account (password required). The deletion
  /// only happens after a grace period; logging in again lets the user cancel
  /// it. This phone is wiped and signed out right away. Returns the server
  /// date of the deletion. Throws if the server refuses.
  Future<String?> deleteAccount({required String password}) async {
    final scheduledAt = await _authApi.deleteAccount(password: password);
    try {
      await NotificationService.instance.cancelAll();
    } catch (_) {}
    await _storage.clearAll();
    state = const AuthState(status: AuthStatus.unauthenticated);
    return scheduledAt;
  }

  /// Cancels a scheduled deletion ("Keep my account").
  Future<void> restoreAccount() async {
    await _authApi.restoreAccount();
    final user = state.user;
    if (user != null) {
      final updated = user.copyWith(clearDeletion: true);
      await _rememberUser(updated);
      state = state.copyWith(user: updated);
    }
  }

  /// Saves which optional modules the user wants and updates the app at once.
  /// Throws if the server refuses, so the caller can undo its switch.
  Future<void> setModules(Set<AppModule> modules) async {
    final ids = AppModule.catalog.where(modules.contains).map((m) => m.id).toList();
    await _authApi.setModules(ids);
    final user = state.user;
    if (user != null) {
      final updated = user.copyWith(modules: ids);
      await _rememberUser(updated);
      state = state.copyWith(user: updated);
    }
  }

  /// Best-effort: keeps the server's idea of "today" aligned with the device.
  /// Older servers answer 404/501, which is fine.
  Future<void> _syncTimezone() async {
    try {
      final tz = await deviceTimezone();
      if (tz != null) await _authApi.setTimezone(tz);
    } catch (_) {}
  }

  void _forceLogout() {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authServiceProvider = StateNotifierProvider<AuthService, AuthState>((ref) {
  return AuthService(
    ref.watch(authApiProvider),
    ref.watch(storageServiceProvider),
    ref.watch(apiClientProvider),
  );
});
