import '../api/api_client.dart';
import '../models/user_model.dart';
import '../i18n/i18n.dart';

/// Result of a successful login/register call.
class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final User user;

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    return AuthResult(
      token: json['token'] as String,
      user: User.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}

class AuthApi {
  AuthApi(this._client);

  final ApiClient _client;

  Future<AuthResult> login({required String username, required String password}) async {
    final json = await _client.post('/auth/login', body: {
      'username': username,
      'password': password,
    });
    return AuthResult.fromJson(json as Map<String, dynamic>);
  }

  Future<AuthResult> register({
    required String email,
    required String username,
    required String password,
    String? timezone,
    List<String>? modules,
  }) async {
    final json = await _client.post('/auth/register', body: {
      'email': email,
      'username': username,
      'password': password,
      if (timezone != null) 'timezone': timezone,
      if (modules != null) 'modules': modules,
      'language': I18n.lang,
    });
    return AuthResult.fromJson(json as Map<String, dynamic>);
  }

  /// GET /auth/config — who can create an account on this server:
  /// `open` (anyone), `invite` (only logged-in users) or `closed`.
  Future<String> registrationMode() async {
    final json = await _client.get('/auth/config');
    return (json as Map<String, dynamic>)['registration'] as String? ?? 'invite';
  }

  /// POST /auth/modules — which optional modules the app shows for this user.
  Future<void> setModules(List<String> modules) async {
    await _client.post('/auth/modules', body: {'modules': modules});
  }

  /// POST /auth/timezone — tells the server the device's IANA timezone so
  /// "today" and streaks follow the user's own day.
  Future<void> setTimezone(String timezone) async {
    await _client.post('/auth/timezone', body: {'timezone': timezone});
  }

  /// POST /auth/forgot — emails a 6-digit code. The answer is the same whether
  /// or not the address has an account.
  Future<void> forgotPassword({required String email}) async {
    await _client.post('/auth/forgot', body: {'email': email, 'language': I18n.lang});
  }

  /// POST /auth/reset — sets a new password using the emailed code.
  Future<void> resetPassword({required String email, required String code, required String password}) async {
    await _client.post('/auth/reset', body: {'email': email, 'code': code, 'password': password});
  }

  /// POST /auth/delete — schedules the deletion of the account after a grace
  /// period. Returns the server date ("YYYY-MM-DD HH:MM:SS") of the deletion.
  Future<String?> deleteAccount({required String password}) async {
    final json = await _client.post('/auth/delete', body: {'password': password, 'language': I18n.lang});
    return (json as Map<String, dynamic>)['scheduled_at'] as String?;
  }

  /// POST /auth/restore — cancels a scheduled deletion.
  Future<void> restoreAccount() async {
    await _client.post('/auth/restore');
  }

  Future<void> logout() async {
    await _client.post('/auth/logout');
  }

  /// POST /auth/refresh — swaps a still-valid token for a fresh one
  /// (sliding expiration, called on every PIN / fingerprint unlock).
  Future<AuthResult> refresh() async {
    final json = await _client.post('/auth/refresh');
    return AuthResult.fromJson(json as Map<String, dynamic>);
  }

  Future<User> me() async {
    final json = await _client.get('/auth/me');
    return User.fromJson(json as Map<String, dynamic>);
  }
}
