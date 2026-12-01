import '../api/api_client.dart';
import '../models/book_model.dart';
import '../models/book_phases_model.dart';

class BooksApi {
  BooksApi(this._client);

  final ApiClient _client;

  Future<List<Book>> getBooks({String? status, int? phase}) async {
    final json = await _client.get('/books', query: {
      if (status != null) 'status': status,
      if (phase != null) 'phase': phase,
    });
    return (json as List<dynamic>).map((e) => Book.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Book> createBook({
    required String title,
    required String author,
    required int phase,
    required String status,
  }) async {
    final json = await _client.post('/books', body: {
      'title': title,
      'author': author,
      'phase': phase,
      'status': status,
    });
    return Book.fromJson(json as Map<String, dynamic>);
  }

  /// The user's own groups (phases, shelves...) and the word used for them.
  Future<BookPhases> getPhases() async {
    final json = await _client.get('/books/phases');
    return BookPhases.fromJson(Map<String, dynamic>.from(json as Map));
  }

  /// Saves the whole list. A group sent without `key` is new.
  Future<BookPhases> savePhases({required String label, required List<Map<String, dynamic>> phases}) async {
    final json = await _client.put('/books/phases', body: {'label': label, 'phases': phases});
    return BookPhases.fromJson(Map<String, dynamic>.from(json as Map));
  }

  Future<BookDetail> getBook(int id) async {
    final json = await _client.get('/books/$id');
    return BookDetail.fromJson(json as Map<String, dynamic>);
  }

  Future<void> updateBook(int id, Map<String, dynamic> fields) async {
    await _client.put('/books/$id', body: fields);
  }

  Future<void> deleteBook(int id) async {
    await _client.delete('/books/$id');
  }

  Future<List<BookQuote>> getQuotes(int bookId) async {
    final json = await _client.get('/books/$bookId/quotes');
    return (json as List<dynamic>).map((e) => BookQuote.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<BookQuote> addQuote(int bookId, {required String content, String? source}) async {
    final json = await _client.post('/books/$bookId/quotes', body: {
      'content': content,
      if (source != null && source.isNotEmpty) 'source': source,
    });
    return BookQuote.fromJson(json as Map<String, dynamic>);
  }

  Future<void> deleteQuote(int quoteId) async {
    await _client.delete('/quotes/$quoteId');
  }
}
