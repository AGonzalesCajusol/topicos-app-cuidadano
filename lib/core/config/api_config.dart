import 'package:flutter/foundation.dart';

abstract final class ApiConfig {
  static const _configuredUrl = String.fromEnvironment('API_BASE_URL');

  static const _productionUrl =
      'https://project-topicos-1.onrender.com/api/v1/ciudadano';

  static const timeout = Duration(seconds: 20);

  static Uri get baseUri {
    final value = _configuredUrl.isNotEmpty ? _configuredUrl : _productionUrl;

    final uri = Uri.tryParse(value);

    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.scheme != 'https' && !(kDebugMode && uri.scheme == 'http'))) {
      throw StateError('La URL de la API no es válida.');
    }

    return uri;
  }

  static const register = 'register';
  static const login = 'login';
  static const profile = 'perfil';
  static const logout = 'logout';
  static const zones = 'zonas';
  static const currentZone = 'zona';
  static const detectZone = 'zonas/detectar';
  static const confirmZone = 'zonas/confirmar';
  static const assignManualZone = 'zonas/asignar-manual';
}
