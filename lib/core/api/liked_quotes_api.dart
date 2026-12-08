import '../models/liked_quote_model.dart';
import 'api_client.dart';

/// Likes on the quote of the hour (dashboard). Stored on the server so they
/// follow the account, not the phone.
class LikedQuotesApi {
  LikedQuotesApi(this._client);

  final ApiClient _client;

  /// GET /liked-quotes — the user's liked quotes, newest first.
  Future<List<LikedQuote>> list() async {
    final json = await _client.get('/liked-quotes');
    final quotes = (json as Map<String, dynamic>)['quotes'] as List<dynamic>? ?? [];
    return quotes.map((e) => LikedQuote.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  /// POST /liked-quotes — idempotent. Returns the quote's key, needed to unlike it.
  Future<String> like({required String text, required String source}) async {
    final json = await _client.post('/liked-quotes', body: {'text': text, 'source': source});
    return (json as Map<String, dynamic>)['key'] as String;
  }

  /// DELETE /liked-quotes/{key}
  Future<void> unlike(String key) async {
    await _client.delete('/liked-quotes/$key');
  }
}
