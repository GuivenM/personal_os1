/// A quote the user liked (GET /liked-quotes).
class LikedQuote {
  const LikedQuote({required this.key, required this.text, required this.source, this.likedAt});

  /// sha1 of the quote text: what the server needs to unlike it.
  final String key;
  final String text;
  final String source;

  /// Server date ("YYYY-MM-DD HH:MM:SS") at which it was liked.
  final String? likedAt;

  DateTime? get likedDate {
    final raw = likedAt;
    return raw == null ? null : DateTime.tryParse(raw.replaceFirst(' ', 'T'));
  }

  factory LikedQuote.fromJson(Map<String, dynamic> json) {
    return LikedQuote(
      key: json['key'] as String? ?? '',
      text: json['text'] as String? ?? '',
      source: json['source'] as String? ?? '',
      likedAt: json['liked_at'] as String?,
    );
  }
}
