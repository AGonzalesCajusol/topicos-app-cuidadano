import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/widgets/app_text_field.dart';

class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    super.key,
    required this.controller,
    this.label = 'Contraseña',
    this.hint = 'Ingresa tu contraseña',
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.forceErrorText,
    this.enabled = true,
    this.labelAbove = false,
    this.autofillHints = const [AutofillHints.password],
    this.textInputAction = TextInputAction.done,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final String? forceErrorText;
  final bool enabled;
  final bool labelAbove;
  final Iterable<String> autofillHints;
  final TextInputAction textInputAction;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      label: widget.label,
      hint: widget.hint,
      controller: widget.controller,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      forceErrorText: widget.forceErrorText,
      enabled: widget.enabled,
      labelAbove: widget.labelAbove,
      obscureText: _obscureText,
      prefixIcon: LucideIcons.lock,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      autocorrect: false,
      enableSuggestions: false,
      suffixIcon: IconButton(
        tooltip: _obscureText ? 'Mostrar contraseña' : 'Ocultar contraseña',
        onPressed: widget.enabled
            ? () {
                setState(() {
                  _obscureText = !_obscureText;
                });
              }
            : null,
        icon: Icon(
          _obscureText ? LucideIcons.eye : LucideIcons.eyeOff,
          size: 20,
        ),
      ),
    );
  }
}
