import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

class AppLoading extends StatelessWidget {
  const AppLoading({this.message, this.inline = false, super.key});

  final String? message;
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: inline ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
        if (message != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Text(message!),
        ],
      ],
    );
    return inline ? content : Center(child: content);
  }
}
