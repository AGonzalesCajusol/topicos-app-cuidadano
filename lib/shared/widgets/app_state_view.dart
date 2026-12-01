import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'app_button.dart';

enum _ViewStatus { loading, empty, error }

class AppStateView extends StatelessWidget {
  const AppStateView.loading({
    super.key,
    this.title = 'Cargando informacion...',
  }) : _status = _ViewStatus.loading,
       message = null,
       onRetry = null;

  const AppStateView.empty({super.key, required this.title, this.message})
    : _status = _ViewStatus.empty,
      onRetry = null;

  const AppStateView.error({
    super.key,
    required this.title,
    this.message,
    required this.onRetry,
  }) : _status = _ViewStatus.error;

  final _ViewStatus _status;
  final String title;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final isError = _status == _ViewStatus.error;
    final isLoading = _status == _ViewStatus.loading;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const CircularProgressIndicator()
            else
              Icon(
                isError ? Icons.error_outline_rounded : Icons.inbox_outlined,
                size: 56,
                color: isError ? AppColors.error : AppColors.textSecondary,
              ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              AppButton(
                label: 'Volver a intentar',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
                fullWidth: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
