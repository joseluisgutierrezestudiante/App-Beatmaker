class ApiMessage {
  const ApiMessage({required this.message, this.code});

  factory ApiMessage.fromJson(Map<String, dynamic> json) {
    final rawMessage = json['message'] ?? json['detail'] ?? json['error'];
    final message = rawMessage is String && rawMessage.isNotEmpty
        ? rawMessage
        : 'Respuesta sin mensaje.';

    final rawCode = json['code'];
    final code = rawCode is num ? rawCode.toInt() : int.tryParse('$rawCode');

    return ApiMessage(message: message, code: code);
  }

  final String message;
  final int? code;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'message': message,
      if (code != null) 'code': code,
    };
  }
}
