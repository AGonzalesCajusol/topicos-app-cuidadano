import 'package:flutter/material.dart';

import '../core/widgets/app_loading.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/auth/presentation/profile_page.dart';
import '../features/auth/services/citizen_auth_service.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({required this.authService, super.key});

  final CitizenAuthService authService;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: authService.hasSession(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: AppLoading(message: 'Cargando sesión'));
        }
        if (snapshot.hasError) return LoginPage(authService: authService);
        return snapshot.data! ? ProfilePage(authService: authService) : LoginPage(authService: authService);
      },
    );
  }
}
