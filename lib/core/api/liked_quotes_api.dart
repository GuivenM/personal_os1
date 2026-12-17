import '../models/liked_quote_model.dart';
import 'api_client.dart';

/// Likes on the quote of the hour (dashboard). Stored on the server so they
/// follow the account, not the phone.
class LikedQuotesApi {
  LikedQuotesApi(this._client);

  final ApiClient _client;

  /// GET /liked-quotes — "my quotes" (typed in + saved from books) and the
  /// quotes liked from the dashboard, each newest first.
  Future<QuotesData> list() async {
    final json = await _client.get('/liked-quotes') as Map<String, dynamic>;
    List<LikedQuote> parse(String field, {bool custom = false, bool fromBook = false}) {
      final raw = json[field] as List<dynamic>? ?? [];
      return raw
          .map((e) => LikedQuote.fromJson(Map<String, dynamic>.from(e as Map), custom: custom, fromBook: fromBook))
          .toList();
    }

    // "YYYY-MM-DD HH:MM:SS" sorts correctly as text.
    final mine = [...parse('custom', custom: true), ...parse('book', fromBook: true)]
      ..sort((a, b) => (b.likedAt ?? '').compareTo(a.likedAt ?? ''));
    return QuotesData(mine: mine, liked: parse('quotes'));
  }

  /// POST /liked-quotes with custom: true — adds a quote the user typed in.
  Future<int> addOwn({required String text, String source = ''}) async {
    final json = await _client.post('/liked-quotes', body: {'text': text, 'source': source, 'custom': true});
    return (json as Map<String, dynamic>)['id'] as int;
  }

  /// DELETE /liked-quotes/{id} — removes one of the user's own quotes.
  Future<void> deleteOwn(int id) async {
    await _client.delete('/liked-quotes/$id');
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
