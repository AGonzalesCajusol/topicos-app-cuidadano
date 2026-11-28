import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_text_field.dart';
import '../providers/citizen_rating_provider.dart';

class RatingFormPage extends StatefulWidget {
  const RatingFormPage({required this.programmingId, required this.provider, super.key});

  final int programmingId;
  final CitizenRatingProvider provider;

  @override
  State<RatingFormPage> createState() => _RatingFormPageState();
}

class _RatingFormPageState extends State<RatingFormPage> {
  final _comment = TextEditingController();
  int _stars = 0;
  String? _message;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Calificar servicio')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const AppHeader(title: '¿Cómo fue tu servicio?', subtitle: 'Tu calificación es inmutable después de enviarla.'),
                const SizedBox(height: AppSpacing.lg),
                Text('Servicio #${widget.programmingId}', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.md),
                Text('Puntuación', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (index) => IconButton(
                      tooltip: '${index + 1} estrella${index == 0 ? '' : 's'}',
                      onPressed: widget.provider.isSubmitting ? null : () => setState(() => _stars = index + 1),
                      icon: Icon(index < _stars ? Icons.star : Icons.star_border, color: AppColors.primary, size: 40),
                    ))),
                if (_stars == 0) Text('Selecciona entre 1 y 5 estrellas.', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                const SizedBox(height: AppSpacing.md),
                AppTextField(controller: _comment, label: 'Comentario (opcional)', hint: 'Máximo 500 caracteres', onChanged: (_) => setState(() {})),
                Align(alignment: Alignment.centerRight, child: Text('${_comment.text.length}/500', style: Theme.of(context).textTheme.bodySmall)),
                if (_message != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(_message!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: AppSpacing.lg),
                AnimatedBuilder(
                  animation: widget.provider,
                  builder: (context, _) => AppButton.primary(label: 'Enviar calificación', onPressed: widget.provider.isSubmitting ? null : _submit, isLoading: widget.provider.isSubmitting),
                ),
              ])),
            ),
          ),
        ),
      );

  Future<void> _submit() async {
    if (_stars < 1 || _stars > 5) {
      setState(() => _message = 'Selecciona una puntuación entre 1 y 5.');
      return;
    }
    if (_comment.text.length > 500) {
      setState(() => _message = 'El comentario no puede superar 500 caracteres.');
      return;
    }
    setState(() => _message = null);
    try {
      await widget.provider.create(programmingId: widget.programmingId, stars: _stars, comment: _comment.text);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (_) => AlertDialog(title: const Text('Calificación enviada'), content: const Text('Tu calificación fue registrada y no puede modificarse.'), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Aceptar'))]));
      if (mounted) context.go('/ratings');
    } on ApiException catch (error) {
      if (mounted) setState(() => _message = error.message);
    }
  }
}
