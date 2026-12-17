/// A quote in "My quotes" (GET /liked-quotes): one the user liked from the
/// dashboard, or one they typed in themselves ([custom]).
class LikedQuote {
  const LikedQuote({
    required this.key,
    required this.text,
    required this.source,
    this.likedAt,
    this.id,
    this.custom = false,
    this.fromBook = false,
  });

  /// sha1 of the quote text: what the server needs to unlike it (empty for own quotes).
  final String key;

  /// Server id of an own quote, needed to delete it.
  final int? id;

  /// True for a quote the user typed in (not liked from the dashboard).
  final bool custom;

  /// True for a quote saved from one of the user's books (managed in the book).
  final bool fromBook;
  final String text;
  final String source;

  /// Server date ("YYYY-MM-DD HH:MM:SS") at which it was liked.
  final String? likedAt;

  DateTime? get likedDate {
    final raw = likedAt;
    return raw == null ? null : DateTime.tryParse(raw.replaceFirst(' ', 'T'));
  }

  factory LikedQuote.fromJson(Map<String, dynamic> json, {bool custom = false, bool fromBook = false}) {
    return LikedQuote(
      fromBook: fromBook,
      id: (json['id'] as num?)?.toInt(),
      custom: custom,
      key: json['key'] as String? ?? '',
      text: json['text'] as String? ?? '',
      source: json['source'] as String? ?? '',
      likedAt: json['liked_at'] as String?,
    );
  }
}

/// The two lists of the quotes screen.
class QuotesData {
  const QuotesData({required this.mine, required this.liked});

  /// Quotes typed in by hand and quotes saved from books, newest first.
  final List<LikedQuote> mine;

  /// Quotes liked from the dashboard, newest first.
  final List<LikedQuote> liked;
}
