enum ApiErrorType {
  validation,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  rateLimited,
  server,
  timeout,
  connection,
  invalidResponse,
  unknown,
}

class ApiException implements Exception {
  const ApiException({
    required this.type,
    required this.message,
    this.statusCode,
    this.code,
    this.errors = const {},
  });

  final ApiErrorType type;
  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, List<String>> errors;

  bool get isUnauthorized => type == ApiErrorType.unauthorized;

  bool get isConflict => type == ApiErrorType.conflict;

  bool get isValidation => type == ApiErrorType.validation;

  bool get isConnectionError =>
      type == ApiErrorType.connection || type == ApiErrorType.timeout;

  @override
  String toString() => 'ApiException: $message';
}
