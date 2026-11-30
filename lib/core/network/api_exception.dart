enum ApiErrorType {
  validation,
  unauthorized,
  forbidden,
  notFound,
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
    this.errors = const {},
  });

  final ApiErrorType type;
  final String message;
  final int? statusCode;
  final Map<String, List<String>> errors;

  bool get isUnauthorized => type == ApiErrorType.unauthorized;

  bool get isValidation => type == ApiErrorType.validation;

  bool get isConnectionError =>
      type == ApiErrorType.connection || type == ApiErrorType.timeout;

  @override
  String toString() => 'ApiException: $message';
}
