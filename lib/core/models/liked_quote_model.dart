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
  });

  /// sha1 of the quote text: what the server needs to unlike it (empty for own quotes).
  final String key;

  /// Server id of an own quote, needed to delete it.
  final int? id;

  /// True for a quote the user typed in (not liked from the dashboard).
  final bool custom;
  final String text;
  final String source;

  /// Server date ("YYYY-MM-DD HH:MM:SS") at which it was liked.
  final String? likedAt;

  DateTime? get likedDate {
    final raw = likedAt;
    return raw == null ? null : DateTime.tryParse(raw.replaceFirst(' ', 'T'));
  }

  factory LikedQuote.fromJson(Map<String, dynamic> json, {bool custom = false}) {
    return LikedQuote(
      id: (json['id'] as num?)?.toInt(),
      custom: custom,
      key: json['key'] as String? ?? '',
      text: json['text'] as String? ?? '',
      source: json['source'] as String? ?? '',
      likedAt: json['liked_at'] as String?,
    );
  }
}
