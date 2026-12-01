import 'package:flutter/widgets.dart';

import '../application/auth_controller.dart';

class AuthScope extends InheritedNotifier<AuthController> {
  const AuthScope({
    super.key,
    required AuthController controller,
    required super.child,
  }) : super(notifier: controller);

  static AuthController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AuthScope>();

    if (scope == null || scope.notifier == null) {
      throw StateError('AuthScope no está disponible en este contexto.');
    }

    return scope.notifier!;
  }

  static AuthController watch(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AuthScope>();

    if (scope == null || scope.notifier == null) {
      throw StateError('AuthScope no está disponible en este contexto.');
    }

    return scope.notifier!;
  }
}
