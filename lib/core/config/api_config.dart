class ApiConfig {
  const ApiConfig({required this.baseUrl, this.apiPrefix = '/api/v1/ciudadano', this.allowInsecureHttp = false});

  const ApiConfig.fromEnvironment()
      : this(
          baseUrl: const String.fromEnvironment('API_BASE_URL', defaultValue: ''),
          allowInsecureHttp: const bool.fromEnvironment('ALLOW_INSECURE_API', defaultValue: false),
        );

  static const current = ApiConfig.fromEnvironment();

  final String baseUrl;
  final String apiPrefix;
  final bool allowInsecureHttp;

  bool get isConfigured => baseUrl.trim().isNotEmpty;

  String? validationError({required bool release}) {
    final value = baseUrl.trim();
    if (value.isEmpty) return 'API_BASE_URL es obligatorio.';

    final uri = Uri.tryParse(value);
    if (uri == null || !uri.isAbsolute || uri.host.isEmpty || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return 'API_BASE_URL debe ser una URL absoluta válida.';
    }
    if (uri.userInfo.isNotEmpty || uri.query.isNotEmpty || uri.fragment.isNotEmpty) {
      return 'API_BASE_URL no puede incluir credenciales, consulta ni fragmento.';
    }
    if (release && uri.scheme != 'https') return 'En release, API_BASE_URL debe utilizar HTTPS.';
    if (!release && uri.scheme == 'http' && !allowInsecureHttp) {
      return 'HTTP solo está permitido en debug con ALLOW_INSECURE_API=true.';
    }
    return null;
  }

  Uri buildUri(String endpoint, {Map<String, dynamic>? queryParameters}) {
    final root = _apiRoot;
    final normalizedEndpoint = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    final uri = Uri.parse('$root$normalizedEndpoint');
    if (queryParameters == null || queryParameters.isEmpty) return uri;

    return uri.replace(
      queryParameters: queryParameters.map(
        (key, value) => MapEntry(key, value?.toString()),
      ),
    );
  }

  String get _apiRoot {
    final normalizedBase = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    final normalizedPrefix = '/${apiPrefix.replaceAll(RegExp(r'^/+|/+$'), '')}';
    if (normalizedBase.endsWith(normalizedPrefix)) return normalizedBase;
    return '$normalizedBase$normalizedPrefix';
  }
}
