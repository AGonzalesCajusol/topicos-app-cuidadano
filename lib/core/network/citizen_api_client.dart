import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../errors/api_exception.dart';
import '../errors/json_contract_exception.dart';
import '../storage/citizen_storage.dart';
import 'api_response.dart';

class CitizenApiClient {
  CitizenApiClient({
    ApiConfig? config,
    CitizenStorage? storage,
    http.Client? client,
    this.onUnauthorized,
    this.timeout = const Duration(seconds: 30),
  })  : _config = config ?? ApiConfig.current,
        _storage = storage ?? CitizenStorage(),
        _client = client ?? http.Client();

  final ApiConfig _config;
  final CitizenStorage _storage;
  final http.Client _client;
  final Future<void> Function()? onUnauthorized;
  final Duration timeout;

  Future<ApiResponse<dynamic>> get(String endpoint, {Map<String, dynamic>? queryParameters}) {
    return _send('GET', endpoint, queryParameters: queryParameters);
  }

  Future<ApiResponse<dynamic>> post(String endpoint, {Map<String, dynamic>? body}) {
    return _send('POST', endpoint, body: body);
  }

  Future<ApiResponse<dynamic>> _send(
    String method,
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? body,
  }) async {
    final token = await _storage.getAccessToken();
    final headers = <String, String>{
      HttpHeaders.acceptHeader: 'application/json',
      HttpHeaders.contentTypeHeader: 'application/json',
    };
    if (token != null && token.trim().isNotEmpty) {
      headers[HttpHeaders.authorizationHeader] = 'Bearer ${token.trim()}';
    }

    try {
      final uri = _config.buildUri(endpoint, queryParameters: queryParameters);
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamedResponse = await _client.send(request).timeout(timeout);
      final response = await http.Response.fromStream(streamedResponse);
      final responseBody = utf8.decode(response.bodyBytes);
      final decoded = _decode(responseBody, rejectInvalidJson: response.statusCode >= 200 && response.statusCode < 300);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (response.statusCode == 401 && token != null && token.trim().isNotEmpty) {
          await onUnauthorized?.call();
        }
        throw _exceptionFor(response.statusCode, decoded, responseBody);
      }
      return ApiResponse.fromJson(decoded is Map<String, dynamic> ? decoded : <String, dynamic>{'data': decoded});
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const RequestTimeoutException();
    } on SocketException {
      throw const NetworkException();
    } on http.ClientException {
      throw const NetworkException();
    }
  }

  Object _decode(String body, {required bool rejectInvalidJson}) {
    if (body.isEmpty) return <String, dynamic>{};
    try {
      return jsonDecode(body);
    } on FormatException {
      if (rejectInvalidJson) throw JsonContractException('La respuesta del servidor no contiene JSON válido.', responseBody: body);
      return <String, dynamic>{'message': body};
    }
  }

  ApiException _exceptionFor(int status, Object decoded, String responseBody) {
    final json = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
    final message = json['message'] as String?;
    final errors = json['errors'] is Map ? Map<String, dynamic>.from(json['errors'] as Map) : <String, dynamic>{};
    final fallback = ApiException(message: message ?? 'Error HTTP $status.', statusCode: status, errors: errors, responseBody: responseBody);
    return switch (status) {
      401 => UnauthorizedException(message: message ?? 'La sesión no es válida.', errors: errors, responseBody: responseBody),
      403 => ForbiddenException(message: message ?? 'Acceso denegado.', errors: errors, responseBody: responseBody),
      404 => NotFoundException(message: message ?? 'Recurso no encontrado.', errors: errors, responseBody: responseBody),
      409 => ConflictException(message: message ?? 'Existe un conflicto con la solicitud.', errors: errors, responseBody: responseBody),
      422 => ValidationException(message: message ?? 'Hay errores de validación.', errors: errors, responseBody: responseBody),
      429 => TooManyRequestsException(message: message ?? 'Demasiadas solicitudes. Inténtalo más tarde.', errors: errors, responseBody: responseBody),
      500 => ServerException(message: message ?? 'Error interno del servidor.', errors: errors, responseBody: responseBody),
      _ => fallback,
    };
  }
}
