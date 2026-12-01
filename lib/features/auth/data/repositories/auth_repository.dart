import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../models/auth_response_model.dart';
import '../models/citizen_model.dart';

abstract interface class AuthRepository {
  Future<AuthResponseModel> register({
    required String dni,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String passwordConfirmation,
  });

  Future<AuthResponseModel> login({
    required String email,
    required String password,
  });

  Future<CitizenModel> profile({required String token});

  Future<void> logout({required String token});
}

class LaravelAuthRepository implements AuthRepository {
  LaravelAuthRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<AuthResponseModel> register({
    required String dni,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await apiClient.post(
      ApiConfig.register,
      body: {
        'dni': dni.trim(),
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );

    return AuthResponseModel.fromJson(response);
  }

  @override
  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    final response = await apiClient.post(
      ApiConfig.login,
      body: {'email': email.trim().toLowerCase(), 'password': password},
    );

    return AuthResponseModel.fromJson(response);
  }

  @override
  Future<CitizenModel> profile({required String token}) async {
    final response = await apiClient.get(ApiConfig.profile, token: token);

    _ensureSuccess(response);

    return CitizenModel.fromJson(response['citizen']);
  }

  @override
  Future<void> logout({required String token}) async {
    final response = await apiClient.post(ApiConfig.logout, token: token);

    _ensureSuccess(response);
  }

  void _ensureSuccess(Map<String, dynamic> response) {
    if (response['success'] != true) {
      throw const ApiException(
        type: ApiErrorType.invalidResponse,
        message: 'La respuesta del servidor no es válida.',
      );
    }
  }
}
