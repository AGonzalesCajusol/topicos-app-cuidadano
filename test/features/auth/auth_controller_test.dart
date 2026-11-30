import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/core/network/api_exception.dart';
import 'package:topicos_ciudadano/core/storage/secure_storage_service.dart';
import 'package:topicos_ciudadano/features/auth/application/auth_controller.dart';
import 'package:topicos_ciudadano/features/auth/data/models/auth_response_model.dart';
import 'package:topicos_ciudadano/features/auth/data/models/citizen_model.dart';
import 'package:topicos_ciudadano/features/auth/data/repositories/auth_repository.dart';

Map<String, dynamic> citizenJson({int? zoneId}) {
  return {
    'id': 1,
    'dni': '01234567',
    'first_name': 'Ciudadano',
    'last_name': 'Prueba',
    'full_name': 'Ciudadano Prueba',
    'email': 'ciudadano@example.com',
    'zone_id': zoneId,
  };
}

AuthResponseModel authResponse({int? zoneId}) {
  return AuthResponseModel.fromJson({
    'success': true,
    'message': 'Autenticación exitosa.',
    'token_type': 'Bearer',
    'access_token': '1|test-token',
    'citizen': citizenJson(zoneId: zoneId),
  });
}

class FakeTokenStorage implements TokenStorage {
  String? token;

  bool failRead = false;
  bool failWrite = false;
  bool failDelete = false;

  @override
  Future<String?> readToken() async {
    if (failRead) {
      throw StateError('Storage read failed');
    }

    return token;
  }

  @override
  Future<void> saveToken(String token) async {
    if (failWrite) {
      throw StateError('Storage write failed');
    }

    this.token = token;
  }

  @override
  Future<void> deleteToken() async {
    if (failDelete) {
      throw StateError('Storage delete failed');
    }

    token = null;
  }
}

class FakeAuthRepository implements AuthRepository {
  int? zoneId;

  ApiException? loginError;
  ApiException? registerError;
  ApiException? profileError;
  ApiException? logoutError;

  int loginCalls = 0;
  int registerCalls = 0;
  int profileCalls = 0;
  int logoutCalls = 0;

  String? lastProfileToken;
  String? lastLogoutToken;

  Completer<AuthResponseModel>? pendingLogin;

  @override
  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    loginCalls++;

    if (loginError != null) {
      throw loginError!;
    }

    final pending = pendingLogin;

    if (pending != null) {
      return pending.future;
    }

    return authResponse(zoneId: zoneId);
  }

  @override
  Future<AuthResponseModel> register({
    required String dni,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    registerCalls++;

    if (registerError != null) {
      throw registerError!;
    }

    return authResponse(zoneId: zoneId);
  }

  @override
  Future<CitizenModel> profile({required String token}) async {
    profileCalls++;
    lastProfileToken = token;

    if (profileError != null) {
      throw profileError!;
    }

    return CitizenModel.fromJson(citizenJson(zoneId: zoneId));
  }

  @override
  Future<void> logout({required String token}) async {
    logoutCalls++;
    lastLogoutToken = token;

    if (logoutError != null) {
      throw logoutError!;
    }
  }
}

void main() {
  late FakeAuthRepository repository;
  late FakeTokenStorage storage;
  late AuthController controller;

  const unauthorizedError = ApiException(
    type: ApiErrorType.unauthorized,
    message: 'No autorizado.',
    statusCode: 401,
  );

  const connectionError = ApiException(
    type: ApiErrorType.connection,
    message: 'Sin conexión.',
  );

  setUp(() {
    repository = FakeAuthRepository();
    storage = FakeTokenStorage();
    controller = AuthController(repository, storage);
  });

  tearDown(() {
    controller.dispose();
  });

  Future<void> login() {
    return controller.login(
      email: 'ciudadano@example.com',
      password: 'Password123!',
    );
  }

  Future<void> register() {
    return controller.register(
      dni: '01234567',
      firstName: 'Ciudadano',
      lastName: 'Prueba',
      email: 'ciudadano@example.com',
      password: 'Password123!',
      passwordConfirmation: 'Password123!',
    );
  }

  test('initial state has no authenticated citizen', () {
    expect(controller.status, AuthStatus.initial);
    expect(controller.isAuthenticated, false);
    expect(controller.isBusy, false);
    expect(controller.citizen, isNull);
    expect(controller.error, isNull);
  });

  test('restoration without token becomes unauthenticated', () async {
    await controller.restoreSession();

    expect(controller.status, AuthStatus.unauthenticated);
    expect(repository.profileCalls, 0);
    expect(controller.isBusy, false);
  });

  test('restores valid session with assigned zone', () async {
    storage.token = '1|test-token';
    repository.zoneId = 3;

    await controller.restoreSession();

    expect(controller.status, AuthStatus.authenticated);
    expect(controller.isAuthenticated, true);
    expect(controller.citizen?.zoneId, 3);
    expect(controller.needsZone, false);
    expect(repository.lastProfileToken, '1|test-token');
  });

  test('restores valid session without assigned zone', () async {
    storage.token = '1|test-token';

    await controller.restoreSession();

    expect(controller.isAuthenticated, true);
    expect(controller.needsZone, true);
  });

  test('expired token is removed during restoration', () async {
    storage.token = 'expired-token';
    repository.profileError = unauthorizedError;

    await controller.restoreSession();

    expect(controller.status, AuthStatus.unauthenticated);
    expect(controller.isAuthenticated, false);
    expect(storage.token, isNull);
  });

  test('forbidden token is removed during restoration', () async {
    storage.token = 'forbidden-token';

    repository.profileError = const ApiException(
      type: ApiErrorType.forbidden,
      message: 'Acceso denegado.',
      statusCode: 403,
    );

    await controller.restoreSession();

    expect(controller.status, AuthStatus.unauthenticated);
    expect(storage.token, isNull);
  });

  test('connection failure preserves token and permits retry', () async {
    storage.token = '1|test-token';
    repository.profileError = connectionError;

    await controller.restoreSession();

    expect(controller.status, AuthStatus.error);
    expect(controller.error?.type, ApiErrorType.connection);
    expect(storage.token, '1|test-token');
    expect(controller.isAuthenticated, false);

    repository.profileError = null;

    await controller.restoreSession();

    expect(controller.status, AuthStatus.authenticated);
    expect(controller.error, isNull);
    expect(storage.token, '1|test-token');
  });

  test('storage read failure is handled', () async {
    storage.failRead = true;

    await controller.restoreSession();

    expect(controller.status, AuthStatus.error);
    expect(controller.error, isNotNull);
    expect(repository.profileCalls, 0);
    expect(controller.isBusy, false);
  });

  test('login stores token and authenticates citizen', () async {
    await controller.restoreSession();

    await login();

    expect(controller.status, AuthStatus.authenticated);
    expect(controller.isAuthenticated, true);
    expect(controller.citizen?.id, 1);
    expect(storage.token, '1|test-token');
    expect(repository.loginCalls, 1);
    expect(controller.isBusy, false);
  });

  test('incorrect credentials do not create session', () async {
    await controller.restoreSession();

    repository.loginError = unauthorizedError;

    await login();

    expect(controller.status, AuthStatus.unauthenticated);
    expect(controller.error?.type, ApiErrorType.unauthorized);
    expect(storage.token, isNull);
    expect(controller.citizen, isNull);
    expect(controller.isBusy, false);
  });

  test('registration stores token and requires zone', () async {
    await controller.restoreSession();

    await register();

    expect(controller.status, AuthStatus.authenticated);
    expect(controller.needsZone, true);
    expect(storage.token, '1|test-token');
    expect(repository.registerCalls, 1);
  });

  test('registration preserves field validation errors', () async {
    await controller.restoreSession();

    repository.registerError = const ApiException(
      type: ApiErrorType.validation,
      message: 'Revise los datos ingresados.',
      statusCode: 422,
      errors: {
        'dni': ['El DNI ya se encuentra registrado.'],
      },
    );

    await register();

    expect(controller.status, AuthStatus.unauthenticated);

    expect(controller.validationErrors['dni'], [
      'El DNI ya se encuentra registrado.',
    ]);

    expect(storage.token, isNull);
  });

  test('storage write failure does not authenticate citizen', () async {
    await controller.restoreSession();

    storage.failWrite = true;

    await login();

    expect(controller.status, AuthStatus.unauthenticated);
    expect(controller.isAuthenticated, false);
    expect(controller.error, isNotNull);
    expect(storage.token, isNull);
    expect(repository.logoutCalls, 1);
  });

  test('logout revokes and deletes current token', () async {
    await controller.restoreSession();
    await login();

    await controller.logout();

    expect(repository.logoutCalls, 1);
    expect(repository.lastLogoutToken, '1|test-token');
    expect(controller.status, AuthStatus.unauthenticated);
    expect(controller.citizen, isNull);
    expect(storage.token, isNull);
  });

  test('logout removes token already invalidated by server', () async {
    await controller.restoreSession();
    await login();

    repository.logoutError = unauthorizedError;

    await controller.logout();

    expect(controller.status, AuthStatus.unauthenticated);
    expect(storage.token, isNull);
    expect(controller.isAuthenticated, false);
  });

  test('logout connection failure preserves session', () async {
    await controller.restoreSession();
    await login();

    repository.logoutError = connectionError;

    await controller.logout();

    expect(controller.status, AuthStatus.authenticated);
    expect(controller.isAuthenticated, true);
    expect(controller.error?.type, ApiErrorType.connection);
    expect(storage.token, '1|test-token');

    repository.logoutError = null;

    await controller.logout();

    expect(controller.status, AuthStatus.unauthenticated);
    expect(storage.token, isNull);
  });

  test('duplicate authentication requests are blocked', () async {
    await controller.restoreSession();

    final pending = Completer<AuthResponseModel>();
    repository.pendingLogin = pending;

    final firstRequest = login();

    expect(controller.isBusy, true);

    await login();
    await register();

    expect(repository.loginCalls, 1);
    expect(repository.registerCalls, 0);

    pending.complete(authResponse());

    await firstRequest;

    expect(controller.isBusy, false);
    expect(controller.isAuthenticated, true);
  });

  test('storage deletion failure blocks local access', () async {
    await controller.restoreSession();
    await login();

    storage.failDelete = true;

    await controller.logout();

    expect(controller.status, AuthStatus.error);
    expect(controller.isAuthenticated, false);
    expect(controller.citizen, isNull);
    expect(controller.error, isNotNull);
    expect(repository.logoutCalls, 1);
  });

  test('listeners receive operation state changes', () async {
    await controller.restoreSession();

    final busyStates = <bool>[];

    controller.addListener(() {
      busyStates.add(controller.isBusy);
    });

    await login();

    expect(busyStates, [true, false]);
  });

  test('login is blocked before session restoration', () async {
    await login();

    expect(repository.loginCalls, 0);
    expect(controller.status, AuthStatus.initial);
  });
}
