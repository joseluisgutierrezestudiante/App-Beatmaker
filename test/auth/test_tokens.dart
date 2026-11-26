import 'dart:convert';

String makeToken({required Map<String, dynamic> payload}) {
  final header = base64Url.encode(
    utf8.encode(jsonEncode({'alg': 'none', 'typ': 'JWT'})),
  );
  final body = base64Url.encode(utf8.encode(jsonEncode(payload)));
  return '$header.$body.sig';
}

DateTime futureExp({int minutes = 60}) =>
    DateTime.now().toUtc().add(Duration(minutes: minutes));
DateTime pastExp() =>
    DateTime.now().toUtc().subtract(const Duration(minutes: 1));
