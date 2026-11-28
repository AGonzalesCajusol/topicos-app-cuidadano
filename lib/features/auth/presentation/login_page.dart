import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_text_field.dart';
import '../services/citizen_auth_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({required this.authService, super.key});

  final CitizenAuthService authService;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _message;
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: AppCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppHeader(title: 'Bienvenido', subtitle: 'Ingresa a TOPICOS Ciudadano'),
                      const SizedBox(height: AppSpacing.lg),
                      if (_message != null) _Message(message: _message!),
                      AppTextField(
                        controller: _emailController,
                        label: 'Correo electrónico',
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: Icons.email_outlined,
                        errorText: _fieldErrors['email'],
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) return 'Ingresa tu correo';
                          if (!value.contains('@')) return 'Ingresa un correo válido';
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _passwordController,
                        label: 'Contraseña',
                        prefixIcon: Icons.lock_outline,
                        obscureText: true,
                        errorText: _fieldErrors['password'],
                        validator: (value) => value == null || value.isEmpty ? 'Ingresa tu contraseña' : null,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton.primary(label: 'Iniciar sesión', onPressed: _isLoading ? null : _submit, isLoading: _isLoading),
                      const SizedBox(height: AppSpacing.sm),
                      Center(
                        child: TextButton(
                          onPressed: _isLoading ? null : () => context.go('/auth/register'),
                          child: const Text('Crear una cuenta'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isLoading = true;
      _message = null;
      _fieldErrors = {};
    });
    try {
      await widget.authService.login(email: _emailController.text.trim(), password: _passwordController.text);
      if (mounted) context.go('/profile');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.message;
        _fieldErrors = _validationErrors(error);
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(color: AppColors.softGreen, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Text(message),
      );
}

Map<String, String> _validationErrors(ApiException error) {
  return error.errors.map((key, value) {
    final message = value is List && value.isNotEmpty ? value.first.toString() : value.toString();
    return MapEntry(key, message);
  });
}
