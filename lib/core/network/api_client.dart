import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient({
    http.Client? client,
    Uri? baseUri,
    this.timeout = ApiConfig.timeout,
  }) : _client = client ?? http.Client(),
       _baseUri = baseUri ?? ApiConfig.baseUri;

  final http.Client _client;
  final Uri _baseUri;
  final Duration timeout;

  Future<Map<String, dynamic>> get(
    String endpoint, {
    String? token,
    Map<String, String>? queryParameters,
  }) {
    return _request(
      'GET',
      endpoint,
      token: token,
      queryParameters: queryParameters,
    );
  }

  Future<Map<String, dynamic>> post(
    String endpoint, {
    String? token,
    Map<String, dynamic>? body,
  }) {
    return _request('POST', endpoint, token: token, body: body);
  }

  Uri _buildUri(String endpoint, Map<String, String>? queryParameters) {
    final segments = endpoint.split('/');

    if (segments.any(
      (segment) => !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(segment),
    )) {
      throw ArgumentError('Endpoint no válido.');
    }

    return _baseUri.replace(
      pathSegments: [
        ..._baseUri.pathSegments.where((segment) => segment.isNotEmpty),
        ...segments,
      ],
      queryParameters: queryParameters,
    );
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String endpoint, {
    String? token,
    Map<String, dynamic>? body,
    Map<String, String>? queryParameters,
  }) async {
    final uri = _buildUri(endpoint, queryParameters);

    final request = http.Request(method, uri)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';

    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';

      request.body = jsonEncode(body);
    }

    try {
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);

      return _handleResponse(response);
    } on TimeoutException {
      throw const ApiException(
        type: ApiErrorType.timeout,
        message: 'El servidor tardó demasiado en responder.',
      );
    } on http.ClientException {
      throw const ApiException(
        type: ApiErrorType.connection,
        message: 'No se pudo conectar con el servidor.',
      );
    }
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    Map<String, dynamic>? data;

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));

      if (decoded is Map<String, dynamic>) {
        data = decoded;
      }
    } on FormatException {
      data = null;
    }

    final status = response.statusCode;

    if (status >= 200 && status < 300) {
      if (data == null) {
        throw ApiException(
          type: ApiErrorType.invalidResponse,
          message: 'El servidor devolvió una respuesta inválida.',
          statusCode: status,
        );
      }

      return data;
    }

    final type = switch (status) {
      401 => ApiErrorType.unauthorized,
      403 => ApiErrorType.forbidden,
      404 => ApiErrorType.notFound,
      409 => ApiErrorType.conflict,
      422 => ApiErrorType.validation,
      429 => ApiErrorType.rateLimited,
      >= 500 => ApiErrorType.server,
      _ => ApiErrorType.unknown,
    };

    final defaultMessage = switch (type) {
      ApiErrorType.unauthorized => 'No autorizado.',
      ApiErrorType.forbidden => 'Acceso denegado.',
      ApiErrorType.notFound => 'Recurso no encontrado.',
      ApiErrorType.conflict =>
        'La información cambió. Actualízala e intenta nuevamente.',
      ApiErrorType.validation => 'Revise los datos ingresados.',
      ApiErrorType.rateLimited => 'Demasiados intentos. Intente más tarde.',
      ApiErrorType.server => 'Ocurrió un error en el servidor.',
      _ => 'No se pudo completar la solicitud.',
    };

    final serverMessage = data?['message'];
    final errors = <String, List<String>>{};
    final rawErrors = data?['errors'];

    if (type == ApiErrorType.validation && rawErrors is Map) {
      for (final entry in rawErrors.entries) {
        if (entry.value is List) {
          errors[entry.key.toString()] = (entry.value as List)
              .whereType<String>()
              .toList();
        }
      }
    }

    final useServerMessage =
        type == ApiErrorType.conflict ||
        type == ApiErrorType.validation ||
        type == ApiErrorType.unauthorized ||
        type == ApiErrorType.forbidden;

    throw ApiException(
      type: type,
      statusCode: status,
      message:
          useServerMessage &&
              serverMessage is String &&
              serverMessage.isNotEmpty
          ? serverMessage
          : defaultMessage,
      code: data?['code'] is String ? data!['code'] as String : null,
      errors: errors,
    );
  }

  void close() {
    _client.close();
  }
}
