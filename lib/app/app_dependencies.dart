import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/storage/secure_storage_service.dart';

import '../features/auth/application/auth_controller.dart';
import '../features/auth/data/repositories/auth_repository.dart';

import '../features/zone/application/zone_controller.dart';
import '../features/zone/data/repositories/zone_repository.dart';
import '../features/zone/data/services/citizen_location_service.dart';

class AppDependencies {
  AppDependencies._({
    required this.auth,
    required this.zoneRepository,
    required this.locationService,
    this._apiClient,
  });

  final AuthController auth;

  final ZoneRepository zoneRepository;
  final CitizenLocationService locationService;

  final ApiClient? _apiClient;

  bool _disposed = false;

  factory AppDependencies.production() {
    final apiClient = ApiClient(baseUri: ApiConfig.baseUri);

    final repository = LaravelAuthRepository(apiClient: apiClient);

    final storage = SecureStorageService();

    final auth = AuthController(repository, storage);

    return AppDependencies._(
      auth: auth,
      zoneRepository: LaravelZoneRepository(apiClient),
      locationService: CitizenLocationService(),
      apiClient: apiClient,
    );
  }

  factory AppDependencies.injected({
    required AuthRepository repository,
    required TokenStorage storage,
    ZoneRepository? zoneRepository,
    CitizenLocationService? locationService,
  }) {
    return AppDependencies._(
      auth: AuthController(repository, storage),
      zoneRepository: zoneRepository ?? _UnavailableZoneRepository(),
      locationService: locationService ?? CitizenLocationService(),
    );
  }

  bool get useMapTiles => _apiClient != null;

  ZoneController createZoneController() {
    if (_disposed) {
      throw StateError('Dependencias no disponibles.');
    }

    return ZoneController(
      auth: auth,
      repository: zoneRepository,
      locationService: locationService,
    );
  }

  void dispose() {
    if (_disposed) return;

    _disposed = true;

    auth.dispose();
    _apiClient?.close();
  }
}

class _UnavailableZoneRepository implements ZoneRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw const ApiException(
      type: ApiErrorType.connection,
      message: 'El repositorio de zonas no está disponible.',
    );
  }
}
