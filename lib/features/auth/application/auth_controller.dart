import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../data/models/auth_response_model.dart';
import '../data/models/citizen_model.dart';
import '../data/repositories/auth_repository.dart';

enum AuthStatus { initial, unauthenticated, authenticated, error }

class AuthController extends ChangeNotifier {
  AuthController(this._repository, this._storage);

  final AuthRepository _repository;
  final TokenStorage _storage;

  AuthStatus _status = AuthStatus.initial;
  CitizenModel? _citizen;
  String? _token;
  ApiException? _error;

  bool _isBusy = false;
  bool _disposed = false;

  AuthStatus get status => _status;
  CitizenModel? get citizen => _citizen;
  ApiException? get error => _error;
  bool get isBusy => _isBusy;

  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && _citizen != null && _token != null;

  bool get needsZone => isAuthenticated && !_citizen!.hasZone;

  String? get errorMessage => _error?.message;

  Map<String, List<String>> get validationErrors => _error?.errors ?? const {};

  Future<void> restoreSession() async {
    if (_status != AuthStatus.initial && _status != AuthStatus.error) {
      return;
    }

    await _run(() async {
      _citizen = null;
      _token = null;

      try {
        final storedToken = await _storage.readToken();

        if (storedToken == null || storedToken.isEmpty) {
          _status = AuthStatus.unauthenticated;
          return;
        }

        final citizen = await _repository.profile(token: storedToken);

        _token = storedToken;
        _citizen = citizen;
        _status = AuthStatus.authenticated;
      } on ApiException catch (error) {
        if (error.isUnauthorized || error.type == ApiErrorType.forbidden) {
          await _clearLocalSession();
          return;
        }

        // Conservar el token ante errores de red o servidor.
        _error = error;
        _status = AuthStatus.error;
      } catch (_) {
        _status = AuthStatus.error;
        _error = const ApiException(
          type: ApiErrorType.unknown,
          message: 'No se pudo recuperar la sesión guardada.',
        );
      }
    });
  }

  Future<void> register({
    required String dni,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    if (_status != AuthStatus.unauthenticated) {
      return;
    }

    await _run(() async {
      final response = await _repository.register(
        dni: dni,
        firstName: firstName,
        lastName: lastName,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );

      await _acceptSession(response);
    });
  }

  Future<void> login({required String email, required String password}) async {
    if (_status != AuthStatus.unauthenticated) {
      return;
    }

    await _run(() async {
      final response = await _repository.login(
        email: email,
        password: password,
      );

      await _acceptSession(response);
    });
  }

  Future<void> logout() async {
    final currentToken = _token;

    if (!isAuthenticated || currentToken == null) {
      return;
    }

    await _run(() async {
      try {
        await _repository.logout(token: currentToken);
      } on ApiException catch (error) {
        if (!error.isUnauthorized) {
          rethrow;
        }

        // El servidor confirma que el token ya no es valido.
      }

      await _clearLocalSession();
    });
  }

  Future<void> _acceptSession(AuthResponseModel response) async {
    try {
      await _storage.saveToken(response.accessToken);
    } catch (_) {
      // Intentar revocar el token que no pudo guardarse.
      try {
        await _repository.logout(token: response.accessToken);
      } catch (_) {
        // La revocacion puede fallar por falta de conexion.
      }

      await _clearLocalSession();

      _error ??= const ApiException(
        type: ApiErrorType.unknown,
        message: 'No se pudo guardar la sesión de forma segura.',
      );

      return;
    }

    _token = response.accessToken;
    _citizen = response.citizen;
    _status = AuthStatus.authenticated;
  }

  Future<void> _clearLocalSession() async {
    _token = null;
    _citizen = null;

    try {
      await _storage.deleteToken();
      _status = AuthStatus.unauthenticated;
    } catch (_) {
      _status = AuthStatus.error;
      _error = const ApiException(
        type: ApiErrorType.unknown,
        message: 'No se pudo eliminar la sesión almacenada.',
      );
    }
  }

  Future<void> _run(Future<void> Function() operation) async {
    if (_isBusy || _disposed) {
      return;
    }

    _isBusy = true;
    _error = null;
    _notifySafely();

    try {
      await operation();
    } on ApiException catch (error) {
      _error = error;
    } catch (_) {
      _error = const ApiException(
        type: ApiErrorType.unknown,
        message: 'No se pudo completar la operación.',
      );
    } finally {
      _isBusy = false;
      _notifySafely();
    }
  }

  void clearError() {
    if (_isBusy || _disposed || _error == null) {
      return;
    }

    _error = null;
    _notifySafely();
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
