import '../utils/json_parsing.dart';

class User {
  const User({
    required this.id,
    required this.username,
    this.createdAt,
    this.visionText,
    this.modules,
  });

  final int id;
  final String username;
  final String? createdAt;
  final String? visionText;

  /// Enabled optional modules (ids); null = never chosen, everything is on.
  final List<String>? modules;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: asInt(json['id']),
      username: json['username'] as String,
      createdAt: json['created_at'] as String?,
      visionText: json['vision_text'] as String?,
      modules: (json['modules'] as List<dynamic>?)?.map((e) => e.toString()).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        if (createdAt != null) 'created_at': createdAt,
        if (visionText != null) 'vision_text': visionText,
        if (modules != null) 'modules': modules,
      };

  User copyWith({List<String>? modules}) {
    return User(
      id: id,
      username: username,
      createdAt: createdAt,
      visionText: visionText,
      modules: modules ?? this.modules,
    );
  }
}
