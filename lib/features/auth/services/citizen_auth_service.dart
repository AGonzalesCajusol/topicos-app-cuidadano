import '../models/citizen_auth_model.dart';
import '../models/citizen_profile_model.dart';
import '../repositories/citizen_auth_repository.dart';

class CitizenAuthService {
  const CitizenAuthService(this._repository);

  final CitizenAuthRepository _repository;

  Future<CitizenAuthModel> login({required String email, required String password}) =>
      _repository.login(email: email, password: password);

  Future<CitizenAuthModel> register({
    required String dni,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) =>
      _repository.register(
        dni: dni,
        firstName: firstName,
        lastName: lastName,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );

  Future<CitizenProfileModel> getProfile() => _repository.getProfile();

  Future<void> logout() => _repository.logout();

  Future<bool> hasSession() => _repository.hasSession();
}
