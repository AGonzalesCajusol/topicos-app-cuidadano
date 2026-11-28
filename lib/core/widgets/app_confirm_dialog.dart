import 'package:flutter/material.dart';

class AppConfirmDialog extends StatelessWidget {
  const AppConfirmDialog({required this.title, required this.message, this.confirmLabel = 'Confirmar', super.key});

  final String title;
  final String message;
  final String confirmLabel;

  static Future<bool?> show({
    required BuildContext context,
    required String title,
    required String message,
    String confirmLabel = 'Confirmar',
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmDialog(title: title, message: message, confirmLabel: confirmLabel),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(confirmLabel)),
      ],
    );
  }
}
