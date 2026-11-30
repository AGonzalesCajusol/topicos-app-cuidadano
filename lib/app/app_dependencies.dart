import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/storage/secure_storage_service.dart';

import '../features/auth/application/auth_controller.dart';
import '../features/auth/data/repositories/auth_repository.dart';

class AppDependencies {
  AppDependencies._(this.auth, [this._apiClient]);

  final AuthController auth;
  final ApiClient? _apiClient;

  bool _disposed = false;

  factory AppDependencies.production() {
    final apiClient = ApiClient(baseUri: ApiConfig.baseUri);

    final repository = LaravelAuthRepository(apiClient: apiClient);

    final storage = SecureStorageService();

    final auth = AuthController(repository, storage);

    return AppDependencies._(auth, apiClient);
  }

  factory AppDependencies.injected({
    required AuthRepository repository,
    required TokenStorage storage,
  }) {
    return AppDependencies._(AuthController(repository, storage));
  }

  void dispose() {
    if (_disposed) {
      return;
    }

    _disposed = true;

    auth.dispose();
    _apiClient?.close();
  }
}
