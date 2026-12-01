import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'widgets/auth_section_header.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final _dni = TextEditingController();
  final _names = TextEditingController();
  final _lastNames = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  bool _submitted = false;

  @override
  void dispose() {
    _dni.dispose();
    _names.dispose();
    _lastNames.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();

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

    await auth.register(
      dni: _dni.text,
      firstName: _names.text,
      lastName: _lastNames.text,
      email: _email.text,
      password: _password.text,
      passwordConfirmation: _confirmation.text,
    );

    if (!mounted) {
      return;
    }

    AuthNavigation.finishSignIn(context, auth);
  }

  void _openLogin() {
    final auth = AuthScope.read(context);

    if (auth.isBusy) {
      return;
    }

    auth.clearError();

    Navigator.of(context)
        .pushNamedAndRemoveUntil('/login', ModalRoute.withName('/'));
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
                eyebrow: 'ÚNETE A TU COMUNIDAD',
                title: 'Crea tu cuenta.',
                description:
                    'Completa tus datos para formar parte '
                    'de una ciudad más limpia y conectada.',
                compact: true,
              ),

              const SizedBox(height: AppDesign.spaceXl),

              if (error != null) ...[
                AuthErrorBanner(message: error, onDismiss: auth.clearError),
                const SizedBox(height: AppDesign.spaceLg),
              ],

              // DATOS PERSONALES
              const AuthSectionHeader(
                title: 'Datos personales',
                description: 'Información de identificación.',
                icon: LucideIcons.user,
              ),

              const SizedBox(height: AppDesign.spaceLg),

              AppTextField(
                label: 'DNI',
                hint: 'Ingresa tus 8 dígitos',
                controller: _dni,
                prefixIcon: LucideIcons.creditCard,
                keyboardType: TextInputType.number,
                validator: AuthValidators.dni,
                textInputAction: TextInputAction.next,
                labelAbove: true,
                enabled: !isBusy,
                onChanged: _clearError,
                forceErrorText: _fieldError(auth, 'dni'),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(8),
                ],
              ),

              const SizedBox(height: AppDesign.spaceMd),

              AppTextField(
                label: 'Nombres',
                hint: 'Tus nombres',
                controller: _names,
                prefixIcon: LucideIcons.user,
                keyboardType: TextInputType.name,
                validator: AuthValidators.firstName,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.givenName],
                labelAbove: true,
                enabled: !isBusy,
                onChanged: _clearError,
                forceErrorText: _fieldError(auth, 'first_name'),
              ),

              const SizedBox(height: AppDesign.spaceMd),

              AppTextField(
                label: 'Apellidos',
                hint: 'Tus apellidos',
                controller: _lastNames,
                prefixIcon: LucideIcons.user,
                keyboardType: TextInputType.name,
                validator: AuthValidators.lastName,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.familyName],
                labelAbove: true,
                enabled: !isBusy,
                onChanged: _clearError,
                forceErrorText: _fieldError(auth, 'last_name'),
              ),

              const SizedBox(height: AppDesign.spaceLg),

              const Divider(),

              const SizedBox(height: AppDesign.spaceLg),

              // DATOS DE ACCESO
              const AuthSectionHeader(
                title: 'Datos de acceso',
                description: 'Credenciales de tu cuenta.',
                icon: LucideIcons.lock,
              ),

              const SizedBox(height: AppDesign.spaceLg),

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

              const SizedBox(height: AppDesign.spaceMd),

              AuthPasswordField(
                controller: _password,
                label: 'Contraseña',
                hint: 'Ingresa tu contraseña',
                validator: AuthValidators.registerPassword,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                labelAbove: true,
                enabled: !isBusy,
                onChanged: _clearError,
                forceErrorText: _fieldError(auth, 'password'),
              ),

              const SizedBox(height: 8),

              const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Text(
                  'Utiliza al menos 8 caracteres.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),

              const SizedBox(height: AppDesign.spaceMd),

              AuthPasswordField(
                controller: _confirmation,
                label: 'Confirmar contraseña',
                hint: 'Repite tu contraseña',
                validator: (value) =>
                    AuthValidators.passwordConfirmation(value, _password.text),
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                labelAbove: true,
                enabled: !isBusy,
                onChanged: _clearError,
                forceErrorText: _fieldError(auth, 'password_confirmation'),
                onFieldSubmitted: (_) => _submit(),
              ),

              const SizedBox(height: AppDesign.spaceXl),

              AppButton(
                label: isBusy ? 'Creando cuenta' : 'Crear cuenta',
                onPressed: isBusy ? null : _submit,
                isLoading: isBusy,
              ),

              const SizedBox(height: AppDesign.spaceLg),

              const Text(
                '¿Ya tienes una cuenta?',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),

              TextButton(
                onPressed: isBusy ? null : _openLogin,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Inicia sesión'),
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
class RegisterPlaceholderPage extends StatelessWidget {
  const RegisterPlaceholderPage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Crear cuenta',
      description: 'Registra una nueva cuenta de ciudadano.',
      icon: Icons.person_add_alt_1,
      actions: actions,
    );
  }
}
