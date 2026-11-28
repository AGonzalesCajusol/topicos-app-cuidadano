import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:topicos_ciudadano/features/auth/models/citizen_auth_model.dart';
import 'package:topicos_ciudadano/features/auth/models/citizen_profile_model.dart';
import 'package:topicos_ciudadano/features/auth/presentation/login_page.dart';
import 'package:topicos_ciudadano/features/auth/repositories/citizen_auth_repository.dart';
import 'package:topicos_ciudadano/features/auth/services/citizen_auth_service.dart';

class _FakeAuthRepository implements CitizenAuthRepository {
  @override
  Future<CitizenAuthModel> login({required String email, required String password}) => throw UnimplementedError();

  @override
  Future<CitizenAuthModel> register({required String dni, required String firstName, required String lastName, required String email, required String password, required String passwordConfirmation}) => throw UnimplementedError();

  @override
  Future<CitizenProfileModel> getProfile() => throw UnimplementedError();

  @override
  Future<void> logout() => throw UnimplementedError();

  @override
  Future<bool> hasSession() async => false;
}

void main() {
  testWidgets('muestra el acceso ciudadano y el campo de contraseña', (tester) async {
    await tester.pumpWidget(MaterialApp(home: LoginPage(authService: CitizenAuthService(_FakeAuthRepository()))));
    expect(find.text('Bienvenido'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });
}
