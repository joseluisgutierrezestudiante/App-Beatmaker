import 'dart:convert';

class OfflineChange {
  const OfflineChange({
    this.id,
    required this.method,
    required this.path,
    this.body,
    required this.createdAt,
  });

  factory OfflineChange.create({
    required String method,
    required String path,
    Object? body,
  }) {
    return OfflineChange(
      method: method,
      path: path,
      body: body == null ? null : jsonEncode(body),
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
  }

  factory OfflineChange.fromMap(Map<String, Object?> map) {
    return OfflineChange(
      id: map['id'] as int?,
      method: map['method'] as String? ?? 'POST',
      path: map['path'] as String? ?? '/',
      body: map['body'] as String?,
      createdAt: map['created_at'] as String? ?? '',
    );
  }

  final int? id;
  final String method;
  final String path;
  final String? body;
  final String createdAt;

  Object? decodedBody() {
    if (body == null) return null;
    try {
      return jsonDecode(body!);
    } on FormatException {
      return null;
    }
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'method': method,
      'path': path,
      'body': body,
      'created_at': createdAt,
    };
  }
}
