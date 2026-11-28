class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.errors = const <String, dynamic>{},
    this.responseBody,
  });

  final String message;
  final int? statusCode;
  final Map<String, dynamic> errors;
  final String? responseBody;

  @override
  String toString() => 'ApiException(statusCode: $statusCode, message: $message)';
}

class UnauthorizedException extends ApiException {
  const UnauthorizedException({super.message = 'La sesión no es válida.', super.errors, super.responseBody}) : super(statusCode: 401);
}

class ForbiddenException extends ApiException {
  const ForbiddenException({super.message = 'Acceso denegado.', super.errors, super.responseBody}) : super(statusCode: 403);
}

class NotFoundException extends ApiException {
  const NotFoundException({super.message = 'Recurso no encontrado.', super.errors, super.responseBody}) : super(statusCode: 404);
}

class ConflictException extends ApiException {
  const ConflictException({super.message = 'Existe un conflicto con la solicitud.', super.errors, super.responseBody}) : super(statusCode: 409);
}

class ValidationException extends ApiException {
  const ValidationException({super.message = 'Hay errores de validación.', super.errors, super.responseBody}) : super(statusCode: 422);
}

class TooManyRequestsException extends ApiException {
  const TooManyRequestsException({super.message = 'Demasiadas solicitudes. Inténtalo más tarde.', super.errors, super.responseBody}) : super(statusCode: 429);
}

class ServerException extends ApiException {
  const ServerException({super.message = 'Error interno del servidor.', super.errors, super.responseBody}) : super(statusCode: 500);
}

class NetworkException extends ApiException {
  const NetworkException({super.message = 'No se pudo conectar con el servidor.', super.responseBody});
}

class RequestTimeoutException extends ApiException {
  const RequestTimeoutException({super.message = 'La solicitud tardó demasiado.', super.responseBody});
}
