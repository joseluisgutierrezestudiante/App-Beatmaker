import 'dart:convert';

String normalizeBaseUrl(String baseUrl) =>
    baseUrl.replaceAll(RegExp(r'/+$'), '');

String normalizeHttpPath(String path) =>
    path.startsWith('/') ? path : '/$path';

String? httpErrorMessage(
  String body, {
  List<String> keys = const <String>['message', 'error', 'detail'],
  bool allowPlainString = false,
}) {
  if (body.isEmpty) return null;

  try {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      for (final key in keys) {
        final value = decoded[key];
        if (value is String && value.isNotEmpty) return value;
      }
    }
    if (allowPlainString && decoded is String && decoded.isNotEmpty) {
      return decoded;
    }
  } on FormatException {
    return null;
  }
  return null;
}
