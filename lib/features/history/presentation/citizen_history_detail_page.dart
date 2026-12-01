import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';

import '../../programming/presentation/widgets/programming_card.dart';
import '../../programming/presentation/widgets/programming_feedback.dart';

import '../application/history_controller.dart';
import '../data/models/history_models.dart';
import 'widgets/history_map.dart';

class CitizenHistoryDetailPage extends StatefulWidget {
  const CitizenHistoryDetailPage({
    super.key,
    required this.programmingId,
    required this.createController,
    this.showTiles = true,
  });

  final int programmingId;
  final HistoryController Function(int?) createController;
  final bool showTiles;

  @override
  State<CitizenHistoryDetailPage> createState() =>
      _CitizenHistoryDetailPageState();
}

class _CitizenHistoryDetailPageState extends State<CitizenHistoryDetailPage> {
  late final HistoryController _controller;

  bool _scheduled = false;
  bool _refreshAfterRating = false;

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
          !_controller.canRequest) {
        return;
      }

      _refreshAfterRating = false;

      unawaited(_controller.loadDetail());
    });
  }

  Future<void> _openRating() async {
    await Navigator.of(context)
        .pushNamed(AppRoutes.rating, arguments: widget.programmingId);

    if (mounted) {
      _refreshAfterRating = true;
      _scheduleLoad();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if ((!_controller.attempted || _refreshAfterRating) &&
            _controller.canRequest) {
          _scheduleLoad();
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Detalle del recorrido'),
            actions: [
              IconButton(
                tooltip: 'Actualizar detalle histórico',
                onPressed: _controller.canRequest
                    ? () => _controller.loadDetail()
                    : null,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: RefreshIndicator(
              onRefresh: () => _controller.loadDetail(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppDesign.pagePadding),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppDesign.maxContentWidth,
                    ),
                    child: _content(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _content() {
    if (_controller.accessLost) {
      return const ProgrammingFeedback(
        title: 'Servicio no disponible',
        message: 'Tu sesión o zona ha cambiado.',
        icon: Icons.lock_outline,
      );
    }

    if (_controller.error != null) {
      return ProgrammingFeedback(
        title: 'No pudimos cargar el recorrido',
        message: _controller.error!.message,
        icon: Icons.cloud_off_outlined,
        onRetry: _controller.canRequest ? () => _controller.loadDetail() : null,
      );
    }

    final result = _controller.detail;

    if (result == null) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final detail = result.detail;
    final item = detail.programming;
    final route = _controller.route;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SERVICIO N.º ${item.id}',
                style: const TextStyle(
                  color: Color(0xFFDCFCE7),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                item.zoneName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Servicio finalizado',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        ProgrammingCard(programming: item),

        const SizedBox(height: 16),

        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _info(
                  Icons.play_circle_outline,
                  'Inicio del recorrido',
                  _time(item.startedAt),
                ),
                const Divider(height: 28),
                _info(
                  Icons.check_circle_outline,
                  'Finalización',
                  _time(item.finishedAt),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        _title('Trayectoria histórica'),

        const SizedBox(height: 12),

        HistoryMap(
          key: ValueKey(route.length),
          perimeter: detail.perimeter,
          route: route,
          showTiles: widget.showTiles,
        ),

        const SizedBox(height: 10),

        Text(
          '${route.length} de ${result.pagination.total} '
          'puntos GPS registrados.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),

        if (route.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'No existen coordenadas GPS válidas para este recorrido.',
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Primer punto: ${_time(route.first.recordedAt)}'),
                Text('Último punto mostrado: ${_time(route.last.recordedAt)}'),
              ],
            ),
          ),

        if (result.pagination.hasMorePages)
          OutlinedButton.icon(
            key: const ValueKey('history-load-more-points'),
            onPressed: _controller.canRequest
                ? () => _controller.loadDetail(append: true)
                : null,
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Cargar más puntos GPS'),
          ),

        if (_controller.isBusy) const LinearProgressIndicator(),

        const SizedBox(height: 10),

        const Text(
          'La línea une las posiciones GPS registradas. '
          'El perímetro mostrado corresponde a la zona actual.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),

        const SizedBox(height: 24),

        _title('Equipo de recolección'),

        const SizedBox(height: 12),

        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _info(
                  Icons.person_outline,
                  'Conductor',
                  detail.driver ?? 'No disponible',
                ),
                const Divider(height: 28),
                _info(
                  Icons.groups_outlined,
                  'Ayudantes',
                  detail.helpers.isEmpty
                      ? 'No disponible'
                      : detail.helpers.join('\n'),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        _title('Tu calificación'),

        const SizedBox(height: 12),

        _rating(result),

        const SizedBox(height: 24),
      ],
    );
  }

  Widget _rating(HistoryDetailModel result) {
    final rating = result.rating;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rating == null) ...[
              const Text('Todavía no has calificado este servicio.'),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const ValueKey('history-open-rating'),
                onPressed: _controller.canRequest ? _openRating : null,
                icon: const Icon(Icons.star_outline),
                label: const Text('Calificar servicio'),
              ),
            ] else ...[
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  for (var index = 1; index <= 5; index++)
                    Icon(
                      index <= rating.stars ? Icons.star : Icons.star_border,
                      color: const Color(0xFFF59E0B),
                      size: 32,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${rating.stars}/5 · Calificado',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const Divider(height: 28),
              Text(rating.comment ?? 'Sin comentario'),
              const SizedBox(height: 12),
              Text(
                'Registrado: ${_time(rating.createdAt)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Calificación registrada. No se puede modificar.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _title(String text) => Text(
    text,
    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
  );

  Widget _info(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 5),
              Text(value),
            ],
          ),
        ),
      ],
    );
  }

  String _time(DateTime? date) {
    if (date == null) return 'No disponible';

    final lima = date.toUtc().subtract(const Duration(hours: 5));

    String pad(int value) => value.toString().padLeft(2, '0');

    return '${pad(lima.day)}/${pad(lima.month)}/${lima.year}'
        ' · ${pad(lima.hour)}:${pad(lima.minute)}';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
