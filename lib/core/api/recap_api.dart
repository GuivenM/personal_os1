import '../api/api_client.dart';
import '../i18n/i18n.dart';
import '../models/month_recap_model.dart';

/// Matches `Controllers\RecapController`:
/// - `GET /recap/months`                       → months that have data
/// - `GET /recap?month=YYYY-MM&language=en|fr` → numbers for the cards (+ an AI note
///   for a finished month, generated once and cached by the server)
class RecapApi {
  RecapApi(this._client);

  final ApiClient _client;

  Future<List<RecapMonth>> getMonths() async {
    final json = await _client.get('/recap/months');
    final list = (json as Map<String, dynamic>)['months'] as List<dynamic>? ?? const [];
    return [for (final m in list) RecapMonth.fromJson(Map<String, dynamic>.from(m as Map))];
  }

  /// The first call for a finished month may take a few seconds (the AI note is
  /// written then); after that it is instant.
  Future<MonthRecap> getRecap(String month) async {
    final json = await _client.get('/recap', query: {'month': month, 'language': I18n.lang});
    return MonthRecap.fromJson(Map<String, dynamic>.from(json as Map));
  }
}
