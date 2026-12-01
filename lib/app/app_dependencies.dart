import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/storage/secure_storage_service.dart';

import '../features/auth/application/auth_controller.dart';
import '../features/auth/data/repositories/auth_repository.dart';

import '../features/zone/application/zone_controller.dart';
import '../features/zone/data/repositories/zone_repository.dart';
import '../features/zone/data/services/citizen_location_service.dart';

import '../features/programming/application/programming_controller.dart';
import '../features/programming/application/programming_detail_controller.dart';
import '../features/tracking/application/tracking_controller.dart';
import '../features/rating/application/rating_controller.dart';
import '../features/history/application/history_controller.dart';
import '../features/programming/data/repositories/programming_repository.dart';

class AppDependencies {
  AppDependencies._(
    this.auth,
    this.zoneRepository,
    this.locationService,
    this.programmingRepository,
    this._apiClient,
  );

  final AuthController auth;
  final ZoneRepository zoneRepository;
  final CitizenLocationService locationService;

  final ProgrammingRepository? programmingRepository;

  final ApiClient? _apiClient;

  bool _disposed = false;

  factory AppDependencies.production() {
    final apiClient = ApiClient(baseUri: ApiConfig.baseUri);

    final repository = LaravelAuthRepository(apiClient: apiClient);

    final storage = SecureStorageService();

    return AppDependencies._(
      AuthController(repository, storage),
      LaravelZoneRepository(apiClient),
      CitizenLocationService(),
      LaravelProgrammingRepository(apiClient),
      apiClient,
    );
  }

  factory AppDependencies.injected({
    required AuthRepository repository,
    required TokenStorage storage,
    ZoneRepository? zoneRepository,
    CitizenLocationService? locationService,
    ProgrammingRepository? programmingRepository,
  }) {
    return AppDependencies._(
      AuthController(repository, storage),
      zoneRepository ?? _UnavailableZoneRepository(),
      locationService ?? CitizenLocationService(),
      programmingRepository,
      null,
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

  HistoryController? createHistoryController(int? programmingId) {
    if (_disposed) {
      throw StateError('Dependencias no disponibles.');
    }

    final repository = programmingRepository;

    if (repository == null) return null;

    return HistoryController(auth, repository, programmingId);
  }

  RatingController? createRatingController(int programmingId) {
    if (_disposed) {
      throw StateError('Dependencias no disponibles.');
    }

    final repository = programmingRepository;

    if (repository == null) return null;

    return RatingController(auth, repository, programmingId);
  }

  TrackingController? createTrackingController(int programmingId) {
    if (_disposed) {
      throw StateError('Dependencias no disponibles.');
    }

    final repository = programmingRepository;

    if (repository == null) return null;

    return TrackingController(auth, repository, programmingId);
  }

  ProgrammingDetailController? createProgrammingDetailController(
    int programmingId,
  ) {
    if (_disposed) {
      throw StateError('Dependencias no disponibles.');
    }

    final repository = programmingRepository;

    if (repository == null) return null;

    return ProgrammingDetailController(auth, repository, programmingId);
  }

  ProgrammingController? createProgrammingController() {
    if (_disposed) {
      throw StateError('Dependencias no disponibles.');
    }

    final repository = programmingRepository;

    if (repository == null) return null;

    return ProgrammingController(auth, repository);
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
