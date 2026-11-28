import '../../../core/network/citizen_api_client.dart';
import '../../../core/storage/citizen_storage.dart';
import '../../../core/auth/citizen_session_manager.dart';
import '../../../core/errors/json_contract_exception.dart';
import '../models/citizen_auth_model.dart';
import '../models/citizen_profile_model.dart';

abstract interface class CitizenAuthRepository {
  Future<CitizenAuthModel> login({required String email, required String password});

  Future<CitizenAuthModel> register({
    required String dni,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String passwordConfirmation,
  });

  Future<CitizenProfileModel> getProfile();

  Future<void> logout();

  Future<bool> hasSession();
}

class CitizenAuthRepositoryImpl implements CitizenAuthRepository {
  CitizenAuthRepositoryImpl({required this.apiClient, required this.storage, this.sessionManager});

  final CitizenApiClient apiClient;
  final CitizenStorage storage;
  final CitizenSessionManager? sessionManager;

  @override
  Future<CitizenAuthModel> login({required String email, required String password}) async {
    final response = await apiClient.post('/login', body: {'email': email, 'password': password});
    return _persistAuth(response.raw);
  }

  @override
  Future<CitizenAuthModel> register({
    required String dni,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await apiClient.post(
      '/register',
      body: {
        'dni': dni,
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
    return _persistAuth(response.raw);
  }

  @override
  Future<CitizenProfileModel> getProfile() async {
    final response = await apiClient.get('/perfil');
    final profile = CitizenProfileModel.fromJson(jsonObject(response.raw['data'], 'data'));
    await storage.saveProfile(profile.toJson());
    return profile;
  }

  @override
  Future<void> logout() async {
    try {
      await apiClient.post('/logout');
    } finally {
      if (sessionManager != null) {
        await sessionManager!.invalidate();
      } else {
        await storage.clearSession();
      }
    }
  }

  @override
  Future<bool> hasSession() async => (await storage.getAccessToken())?.isNotEmpty ?? false;

  Future<CitizenAuthModel> _persistAuth(Map<String, dynamic> json) async {
    final auth = CitizenAuthModel.fromJson(json);
    await storage.saveAccessToken(auth.accessToken);
    await storage.saveProfile(auth.citizen.toJson());
    sessionManager?.markAuthenticated();
    return auth;
  }
}
