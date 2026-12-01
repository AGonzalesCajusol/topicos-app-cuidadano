import 'dart:convert';

abstract final class AuthValidators {
  static String? dni(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Ingresa tu DNI.';
    }

    if (text.length != 8 || !RegExp(r'^[0-9]{8}$').hasMatch(text)) {
      return 'El DNI debe contener 8 dígitos.';
    }

    return null;
  }

  static String? firstName(String? value) {
    return _name(value, 'tus nombres');
  }

  static String? lastName(String? value) {
    return _name(value, 'tus apellidos');
  }

  static String? _name(String? value, String field) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Ingresa $field.';
    }

    if (text.runes.length > 100) {
      return 'No debe superar los 100 caracteres.';
    }

    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Ingresa tu correo electrónico.';
    }

    if (text.runes.length > 150) {
      return 'El correo no debe superar los 150 caracteres.';
    }

    final pattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

    if (!pattern.hasMatch(text)) {
      return 'Ingresa un correo electrónico válido.';
    }

    return null;
  }

  static String? loginPassword(String? value) {
    final text = value ?? '';

    if (text.trim().isEmpty) {
      return 'Ingresa tu contraseña.';
    }

    if (text.contains('\u0000')) {
      return 'La contraseña contiene caracteres inválidos.';
    }

    if (utf8.encode(text).length > 72) {
      return 'La contraseña es demasiado larga.';
    }

    return null;
  }

  static String? registerPassword(String? value) {
    final error = loginPassword(value);

    if (error != null) {
      return error;
    }

    if (value!.runes.length < 8) {
      return 'La contraseña debe tener al menos 8 caracteres.';
    }

    return null;
  }

  static String? passwordConfirmation(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Confirma tu contraseña.';
    }

    if (value != password) {
      return 'Las contraseñas no coinciden.';
    }

    return null;
  }
}
