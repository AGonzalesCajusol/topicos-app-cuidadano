import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';

import '../../programming/presentation/widgets/programming_card.dart';
import '../../programming/presentation/widgets/programming_feedback.dart';

import '../application/rating_controller.dart';
import '../data/models/rating_models.dart';

class CitizenRatingPage extends StatefulWidget {
  const CitizenRatingPage({
    super.key,
    required this.programmingId,
    required this.createController,
  });

  final int programmingId;
  final RatingController Function(int) createController;

  @override
  State<CitizenRatingPage> createState() => _CitizenRatingPageState();
}

class _CitizenRatingPageState extends State<CitizenRatingPage> {
  late final RatingController _controller;

  final _comment = TextEditingController();

  int _stars = 0;

  bool _scheduled = false;
  bool _confirming = false;

  static const _labels = [
    'Selecciona una calificación',
    'Muy malo',
    'Malo',
    'Regular',
    'Bueno',
    'Excelente',
  ];

  @override
  void initState() {
    super.initState();

    _controller = widget.createController(widget.programmingId);
  }

  void _scheduleLoad() {
    if (_scheduled) return;

    _scheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;

      if (!mounted ||
          ModalRoute.of(context)?.isCurrent != true ||
          !_controller.canRequest ||
          _controller.attempted) {
        return;
      }

      unawaited(_controller.load());
    });
  }

  Future<void> _confirmRating() async {
    if (_confirming ||
        !_controller.canSubmit ||
        _stars == 0 ||
        _comment.text.runes.length > 500) {
      return;
    }

    final stars = _stars;
    final comment = _comment.text.trim();

    _confirming = true;

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Confirmar calificación'),
          content: Text(
            'Registrarás $stars de 5 estrellas. '
            'Después de enviar tu opinión no podrás modificarla.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              key: const ValueKey('confirm-rating'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true || !_controller.canSubmit) {
        return;
      }

      await _controller.submit(stars: stars, comment: comment);

      if (mounted && _controller.result?.alreadyRated == true) {
        _comment.clear();
      }
    } finally {
      _confirming = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (!_controller.attempted && _controller.canRequest) {
          _scheduleLoad();
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Calificar servicio'),
            actions: [
              IconButton(
                tooltip: 'Consultar calificación',
                onPressed: _controller.canRequest ? _controller.load : null,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDesign.pagePadding),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppDesign.maxContentWidth,
                  ),
                  child: _buildContent(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent() {
    if (_controller.accessLost) {
      return const ProgrammingFeedback(
        title: 'Calificación no disponible',
        message: 'Tu sesión o zona ha cambiado.',
        icon: Icons.lock_outline,
      );
    }

    if (_controller.isBusy) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_controller.error != null) {
      return ProgrammingFeedback(
        title: 'Consulta nuevamente la calificación',
        message: _controller.error!.message,
        icon: Icons.cloud_off_outlined,
        onRetry: _controller.canRequest ? _controller.load : null,
      );
    }

    final result = _controller.result;

    if (result == null) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, Color(0xFF15803D)],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SERVICIO N.º ${result.programmingId}',
                style: const TextStyle(
                  color: Color(0xFFDCFCE7),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                result.programming.zoneName,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        ProgrammingCard(programming: result.programming),

        const SizedBox(height: 24),

        if (result.rating != null)
          _buildSavedRating(result.rating!)
        else if (result.canRate)
          _buildForm()
        else
          const ProgrammingFeedback(
            title: 'Servicio pendiente de finalizar',
            message:
                'Podrás registrar tu opinión cuando finalice el recorrido.',
            icon: Icons.lock_outline,
          ),

        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildForm() {
    final length = _comment.text.runes.length;
    final validComment = length <= 500;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.rate_review_outlined,
              size: 48,
              color: AppColors.primary,
            ),

            const SizedBox(height: 16),

            const Text(
              '¿Cómo fue el servicio?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),

            const SizedBox(height: 8),

            const Text(
              'Tu opinión nos ayuda a mejorar la recolección.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),

            const SizedBox(height: 20),

            _starRow(_stars, editable: true),

            const SizedBox(height: 8),

            Text(
              _labels[_stars],
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Comentario opcional',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),

            const SizedBox(height: 10),

            TextField(
              key: const ValueKey('rating-comment'),
              controller: _comment,
              minLines: 4,
              maxLines: 6,
              maxLength: 500,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cuéntanos tu experiencia...',
                border: const OutlineInputBorder(),
                errorText: validComment
                    ? null
                    : 'No puedes superar los 500 caracteres.',
                counterText: '$length/500',
              ),
            ),

            const SizedBox(height: 14),

            const Text(
              'Una vez enviada, la calificación no podrá modificarse.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),

            const SizedBox(height: 18),

            FilledButton.icon(
              key: const ValueKey('submit-rating'),
              onPressed: _stars > 0 && validComment && _controller.canSubmit
                  ? _confirmRating
                  : null,
              icon: const Icon(Icons.send_outlined),
              label: const Text('Enviar calificación'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedRating(CitizenRatingModel rating) {
    final lima = rating.createdAt.toUtc().subtract(const Duration(hours: 5));

    final day = lima.day.toString().padLeft(2, '0');
    final month = lima.month.toString().padLeft(2, '0');

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.check_circle, color: AppColors.success, size: 52),

            const SizedBox(height: 16),

            const Text(
              'Gracias por tu opinión',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),

            const SizedBox(height: 12),

            _starRow(rating.stars, editable: false),

            Text(
              '${rating.stars}/5 · ${_labels[rating.stars]}',
              textAlign: TextAlign.center,
            ),

            const Divider(height: 32),

            const Text(
              'Tu comentario',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),

            const SizedBox(height: 8),

            Text(rating.comment ?? 'Sin comentario'),

            const SizedBox(height: 16),

            Text(
              'Registrado el $day/$month/${lima.year}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Calificación registrada. No se puede modificar.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _starRow(int stars, {required bool editable}) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 2,
      children: [
        for (var index = 1; index <= 5; index++)
          if (editable)
            IconButton(
              key: ValueKey('rating-star-$index'),
              tooltip: '$index estrellas',
              onPressed: _controller.canSubmit
                  ? () => setState(() => _stars = index)
                  : null,
              iconSize: 36,
              icon: Icon(
                index <= stars ? Icons.star : Icons.star_border,
                color: index <= stars
                    ? const Color(0xFFF59E0B)
                    : AppColors.textSecondary,
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                index <= stars ? Icons.star : Icons.star_border,
                size: 36,
                color: index <= stars
                    ? const Color(0xFFF59E0B)
                    : AppColors.textSecondary,
              ),
            ),
      ],
    );
  }

  @override
  void dispose() {
    _comment.dispose();
    _controller.dispose();

    super.dispose();
  }
}
