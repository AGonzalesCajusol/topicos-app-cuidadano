import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/navigation/auth_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_placeholder_page.dart';
import '../../../shared/widgets/app_text_field.dart';

import '../application/auth_controller.dart';
import 'auth_scope.dart';
import 'validators/auth_validators.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/auth_intro.dart';
import 'widgets/auth_password_field.dart';
import 'widgets/auth_scaffold.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();

  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _submitted = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();

    super.dispose();
  }

  String? _fieldError(AuthController auth, String field) {
    if (!_submitted) {
      return null;
    }

    final errors = auth.validationErrors[field];

    if (errors == null || errors.isEmpty) {
      return null;
    }

    return errors.first;
  }

  void _clearError(String value) {
    AuthScope.read(context).clearError();
  }

  Future<void> _submit() async {
    final auth = AuthScope.read(context);

    if (auth.isBusy || auth.status != AuthStatus.unauthenticated) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _submitted = true;
    });

    await auth.login(email: _email.text, password: _password.text);

    if (!mounted) {
      return;
    }

    AuthNavigation.finishSignIn(context, auth);
  }

  void _openRegister() {
    final auth = AuthScope.read(context);

    if (auth.isBusy) {
      return;
    }

    auth.clearError();

    Navigator.of(context).pushNamed('/register');
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.watch(context);

    final isBusy = auth.isBusy;

    final error = _submitted ? auth.errorMessage : null;

    return PopScope(
      canPop: !isBusy,
      child: AuthScaffold(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthIntro(
                eyebrow: 'ACCESO CIUDADANO',
                title: 'Bienvenido de vuelta.',
                description:
                    'Ingresa para conocer los servicios '
                    'de recolección de tu ciudad.',
              ),

              const SizedBox(height: AppDesign.spaceXl),

              if (error != null) ...[
                AuthErrorBanner(message: error, onDismiss: auth.clearError),
                const SizedBox(height: AppDesign.spaceLg),
              ],

              AppTextField(
                label: 'Correo electrónico',
                hint: 'nombre@ejemplo.com',
                controller: _email,
                prefixIcon: LucideIcons.mail,
                keyboardType: TextInputType.emailAddress,
                validator: AuthValidators.email,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                enableSuggestions: false,
                labelAbove: true,
                enabled: !isBusy,
                onChanged: _clearError,
                forceErrorText: _fieldError(auth, 'email'),
              ),

              const SizedBox(height: 22),

              AuthPasswordField(
                controller: _password,
                validator: AuthValidators.loginPassword,
                labelAbove: true,
                enabled: !isBusy,
                onChanged: _clearError,
                forceErrorText: _fieldError(auth, 'password'),
                onFieldSubmitted: (_) => _submit(),
              ),

              const SizedBox(height: AppDesign.spaceXl),

              AppButton(
                label: isBusy ? 'Iniciando sesión' : 'Iniciar sesión',
                isLoading: isBusy,
                onPressed: isBusy ? null : _submit,
              ),

              const SizedBox(height: AppDesign.spaceLg),

              const Text(
                '¿No tienes una cuenta?',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),

              TextButton(
                onPressed: isBusy ? null : _openRegister,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Regístrate aquí'),
              ),

              const SizedBox(height: AppDesign.spaceLg),
            ],
          ),
        ),
      ),
    );
  }
}

// Componente anterior conservado temporalmente.
class LoginPlaceholderPage extends StatelessWidget {
  const LoginPlaceholderPage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Iniciar sesión',
      description: 'Accede a tu cuenta de ciudadano.',
      icon: Icons.login,
      actions: actions,
    );
  }
}
