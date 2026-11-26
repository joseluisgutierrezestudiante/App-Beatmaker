class RestException implements Exception {
  const RestException(this.message, {this.statusCode, this.isTimeout = false});

  final String message;
  final int? statusCode;
  final bool isTimeout;

  @override
  String toString() => message;
}

class BadRequestException extends RestException {
  const BadRequestException(super.message) : super(statusCode: 400);
}

class UnauthorizedRestException extends RestException {
  const UnauthorizedRestException()
    : super('Tu sesión ha expirado. Vuelve a entrar.', statusCode: 401);
}

class NotFoundException extends RestException {
  const NotFoundException(super.message) : super(statusCode: 404);
}

class ServerException extends RestException {
  const ServerException(super.message, {int statusCode = 500})
    : super(statusCode: statusCode);
}

class NetworkException extends RestException {
  const NetworkException(super.message, {super.isTimeout});
}
