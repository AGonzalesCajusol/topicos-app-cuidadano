import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_text_field.dart';
import '../services/citizen_auth_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({required this.authService, super.key});

  final CitizenAuthService authService;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _dni = TextEditingController();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _isLoading = false;
  String? _message;
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    for (final controller in [_dni, _firstName, _lastName, _email, _password, _confirmation]) {
      controller.dispose();
    }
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
              constraints: const BoxConstraints(maxWidth: 560),
              child: AppCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppHeader(title: 'Crear cuenta', subtitle: 'Regístrate como ciudadano TOPICOS'),
                      const SizedBox(height: AppSpacing.lg),
                      if (_message != null) _RegisterMessage(message: _message!),
                      AppTextField(controller: _dni, label: 'DNI', keyboardType: TextInputType.number, prefixIcon: Icons.badge_outlined, errorText: _fieldErrors['dni'], validator: (value) => value == null || !RegExp(r'^\d{8}$').hasMatch(value) ? 'Ingresa un DNI de 8 dígitos' : null),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(controller: _firstName, label: 'Nombres', prefixIcon: Icons.person_outline, errorText: _fieldErrors['first_name'], validator: _required('Ingresa tus nombres')),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(controller: _lastName, label: 'Apellidos', prefixIcon: Icons.person_outline, errorText: _fieldErrors['last_name'], validator: _required('Ingresa tus apellidos')),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(controller: _email, label: 'Correo electrónico', keyboardType: TextInputType.emailAddress, prefixIcon: Icons.email_outlined, errorText: _fieldErrors['email'], validator: (value) => value == null || !value.contains('@') ? 'Ingresa un correo válido' : null),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(controller: _password, label: 'Contraseña', prefixIcon: Icons.lock_outline, obscureText: true, errorText: _fieldErrors['password'], validator: (value) => value == null || value.length < 8 ? 'La contraseña debe cumplir los requisitos' : null),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(controller: _confirmation, label: 'Confirmar contraseña', prefixIcon: Icons.lock_reset_outlined, obscureText: true, errorText: _fieldErrors['password_confirmation'], validator: (value) => value != _password.text ? 'Las contraseñas no coinciden' : null),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton.primary(label: 'Registrarme', onPressed: _isLoading ? null : _submit, isLoading: _isLoading),
                      const SizedBox(height: AppSpacing.sm),
                      Center(child: TextButton(onPressed: _isLoading ? null : () => context.go('/auth/login'), child: const Text('Ya tengo una cuenta'))),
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

  String? Function(String?) _required(String message) => (value) => value == null || value.trim().isEmpty ? message : null;

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isLoading = true;
      _message = null;
      _fieldErrors = {};
    });
    try {
      await widget.authService.register(
        dni: _dni.text.trim(),
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        passwordConfirmation: _confirmation.text,
      );
      if (mounted) context.go('/profile');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.message;
        _fieldErrors = error.errors.map((key, value) => MapEntry(key, value is List && value.isNotEmpty ? value.first.toString() : value.toString()));
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

class _RegisterMessage extends StatelessWidget {
  const _RegisterMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: AppSpacing.md), child: Text(message, style: TextStyle(color: Theme.of(context).colorScheme.error)));
}
