import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';
import '../../zone/presentation/widgets/zone_map.dart';
import '../../history/application/history_controller.dart';
import '../../history/presentation/widgets/history_map.dart';

import '../application/programming_detail_controller.dart';
import '../data/models/programming_detail_model.dart';
import 'widgets/programming_calendar.dart';
import 'widgets/programming_card.dart';
import 'widgets/programming_feedback.dart';

class CitizenProgrammingDetailPage extends StatefulWidget {
  const CitizenProgrammingDetailPage({
    super.key,
    required this.programmingId,
    required this.createController,
    this.createHistoryController,
    this.showTiles = true,
  });

  final int programmingId;

  final ProgrammingDetailController Function(int) createController;
  final HistoryController Function(int?)? createHistoryController;

  final bool showTiles;

  @override
  State<CitizenProgrammingDetailPage> createState() =>
      _CitizenProgrammingDetailPageState();
}

class _CitizenProgrammingDetailPageState
    extends State<CitizenProgrammingDetailPage> {
  late final ProgrammingDetailController _controller;

  bool _scheduled = false;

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
          _controller.status != ProgrammingDetailStatus.initial) {
        return;
      }

      unawaited(_controller.load());
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.status == ProgrammingDetailStatus.initial &&
            _controller.canRequest) {
          _scheduleLoad();
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Detalle del servicio'),
            actions: [
              IconButton(
                tooltip: 'Actualizar detalle',
                onPressed: _controller.canRequest ? _controller.refresh : null,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: RefreshIndicator(
              onRefresh: _controller.refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppDesign.pagePadding),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppDesign.maxContentWidth,
                    ),
                    child: _buildContent(context),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_controller.accessLost) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ProgrammingFeedback(
            title: 'Servicio no disponible',
            message:
                'Tu sesión o zona ha cambiado. '
                'Consulta nuevamente tus programaciones.',
            icon: Icons.lock_outline,
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('Volver'),
          ),
        ],
      );
    }

    if (_controller.isBusy ||
        _controller.status == ProgrammingDetailStatus.initial) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_controller.error != null) {
      return ProgrammingFeedback(
        title: 'No pudimos cargar el servicio',
        message: _controller.error!.message,
        icon: Icons.cloud_off_outlined,
        onRetry: _controller.canRequest ? _controller.refresh : null,
      );
    }

    final detail = _controller.detail;

    if (detail == null) {
      return const ProgrammingFeedback(
        title: 'Servicio no disponible',
        message: 'No se encontró información del servicio.',
        icon: Icons.event_busy_outlined,
      );
    }

    return _DetailContent(
      detail: detail,
      showTiles: widget.showTiles,
      createHistoryController: widget.createHistoryController,
    );
  }

  @override
  void dispose() {
    _controller.dispose();

    super.dispose();
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({
    required this.detail,
    required this.showTiles,
    required this.createHistoryController,
  });

  final ProgrammingDetailModel detail;
  final bool showTiles;
  final HistoryController Function(int?)? createHistoryController;

  @override
  Widget build(BuildContext context) {
    final item = detail.programming;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, Color(0xFF15803D)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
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
                  fontSize: 12,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                item.zoneName,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 25,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${programmingDateLabel(item.date)} '
                'de ${item.date.year}',
                style: const TextStyle(color: Color(0xFFDCFCE7), height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        ProgrammingCard(programming: item),

        if (detail.isFinished) ...[
          const SizedBox(height: 14),

          FilledButton.icon(
            key: const ValueKey('open-programming-rating'),
            onPressed: () {
              Navigator.of(context)
                  .pushNamed(AppRoutes.rating, arguments: item.id);
            },
            icon: const Icon(Icons.star_outline),
            label: const Text('Calificar servicio'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
        ],

        if (!detail.isFinished) ...[
          const SizedBox(height: 14),

          FilledButton.icon(
            key: const ValueKey('open-programming-tracking'),
            onPressed: () {
              Navigator.of(context)
                  .pushNamed(AppRoutes.tracking, arguments: item.id);
            },
            icon: const Icon(Icons.map_outlined),
            label: const Text('Ver seguimiento'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
        ],

        const SizedBox(height: 26),
        const _SectionTitle('Equipo de recolección'),
        const SizedBox(height: 12),

        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PersonRow(
                  name: detail.driver ?? 'No disponible',
                  role: 'Conductor',
                  icon: Icons.airline_seat_recline_normal,
                ),
                const Divider(height: 28),

                if (detail.helpers.isEmpty)
                  const Text(
                    'No hay información de ayudantes.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else
                  for (
                    var index = 0;
                    index < detail.helpers.length;
                    index++
                  ) ...[
                    if (index > 0) const Divider(height: 28),
                    _PersonRow(
                      name: detail.helpers[index],
                      role: 'Ayudante de recolección',
                      icon: Icons.person_outline,
                    ),
                  ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 26),
        const _SectionTitle('Estado del recorrido'),
        const SizedBox(height: 12),

        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _ProgressRow(
                  label: 'Inicio del recorrido',
                  completed: item.routeStarted,
                  value: _routeTime(item.startedAt, item.routeStarted),
                ),
                const Divider(height: 28),
                _ProgressRow(
                  label: 'Fin del recorrido',
                  completed: item.routeFinished,
                  value: _routeTime(item.finishedAt, item.routeFinished),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 26),
        if (detail.isFinished) ...[
          const _SectionTitle('Recorrido GPS realizado por el camión'),
          const SizedBox(height: 8),
          const Text(
            'Esta trayectoria se construye con las posiciones GPS guardadas durante el servicio.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          if (createHistoryController != null)
            _CompletedRouteSection(
              programmingId: item.id,
              createController: createHistoryController!,
              showTiles: showTiles,
            )
          else
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pushNamed(
                AppRoutes.historyDetail,
                arguments: item.id,
              ),
              icon: const Icon(Icons.route_rounded),
              label: const Text('Ver recorrido realizado'),
            ),
        ] else ...[
          const _SectionTitle('Área de cobertura'),
          const SizedBox(height: 8),
          const Text(
            'Este polígono solo indica el sector asignado. El recorrido GPS se muestra en Seguimiento cuando el vehículo inicia.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          ZoneMap(
            zones: const [],
            perimeter: detail.perimeter,
            showTiles: showTiles,
          ),
        ],

        const SizedBox(height: 26),
      ],
    );
  }

  String _routeTime(DateTime? value, bool completed) {
    if (value == null) {
      return completed ? 'Hora no disponible' : 'Pendiente';
    }

    final lima = value.toUtc().subtract(const Duration(hours: 5));

    final hours = lima.hour.toString().padLeft(2, '0');
    final minutes = lima.minute.toString().padLeft(2, '0');
    final day = lima.day.toString().padLeft(2, '0');
    final month = lima.month.toString().padLeft(2, '0');

    return '$day/$month/${lima.year} · $hours:$minutes';
  }
}


class _CompletedRouteSection extends StatefulWidget {
  const _CompletedRouteSection({
    required this.programmingId,
    required this.createController,
    required this.showTiles,
  });

  final int programmingId;
  final HistoryController Function(int?) createController;
  final bool showTiles;

  @override
  State<_CompletedRouteSection> createState() => _CompletedRouteSectionState();
}

class _CompletedRouteSectionState extends State<_CompletedRouteSection> {
  late final HistoryController _controller;
  bool _scheduled = false;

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

      unawaited(_controller.loadDetail());
    });
  }

  String _gpsTime(DateTime value) {
    final lima = value.toUtc().subtract(const Duration(hours: 5));
    final day = lima.day.toString().padLeft(2, '0');
    final month = lima.month.toString().padLeft(2, '0');
    final year = lima.year.toString();
    final hour = lima.hour.toString().padLeft(2, '0');
    final minute = lima.minute.toString().padLeft(2, '0');

    return '$day/$month/$year · $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (!_controller.attempted && _controller.canRequest) {
          _scheduleLoad();
        }

        if (_controller.accessLost) {
          return const ProgrammingFeedback(
            title: 'Recorrido no disponible',
            message: 'Tu sesión o zona ha cambiado.',
            icon: Icons.lock_outline,
          );
        }

        if (_controller.error != null) {
          return ProgrammingFeedback(
            title: 'No pudimos cargar el recorrido GPS',
            message: _controller.error!.message,
            icon: Icons.cloud_off_outlined,
            onRetry: _controller.canRequest
                ? () => _controller.loadDetail()
                : null,
          );
        }

        final historical = _controller.detail;

        if (historical == null) {
          return const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final route = _controller.route;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.route_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${historical.pagination.total} puntos GPS registrados',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Actualizar recorrido GPS',
                  onPressed: _controller.canRequest
                      ? () => _controller.loadDetail()
                      : null,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (route.isEmpty)
              const ProgrammingFeedback(
                title: 'No hay un recorrido GPS registrado',
                message:
                    'El servicio figura como finalizado, pero no hay coordenadas GPS disponibles para dibujar la trayectoria del camión.',
                icon: Icons.location_off_outlined,
              )
            else ...[
              HistoryMap(
                key: ValueKey('service-route-map-${route.length}'),
                perimeter: historical.detail.perimeter,
                route: route,
                showTiles: widget.showTiles,
              ),
              const SizedBox(height: 12),
              if (route.length == 1)
                const Text(
                  'Solo se guardó un punto GPS. Se muestra su ubicación, pero no alcanza para trazar una trayectoria.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.5,
                  ),
                )
              else
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _GpsPointInfo(
                          label: 'Inicio registrado',
                          value: _gpsTime(route.first.recordedAt),
                          icon: Icons.play_circle_outline_rounded,
                        ),
                        const Divider(height: 22),
                        _GpsPointInfo(
                          label: 'Última posición mostrada',
                          value: _gpsTime(route.last.recordedAt),
                          icon: Icons.flag_outlined,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            if (historical.pagination.hasMorePages) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const ValueKey('detail-load-more-gps-points'),
                onPressed: _controller.canRequest
                    ? () => _controller.loadDetail(append: true)
                    : null,
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Cargar más puntos GPS'),
              ),
            ],
            if (_controller.isBusy)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(),
              ),
            const SizedBox(height: 8),
            const Text(
              'La línea une únicamente las coordenadas guardadas del vehículo. El perímetro del sector se mantiene como referencia tenue.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _GpsPointInfo extends StatelessWidget {
  const _GpsPointInfo({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.name,
    required this.role,
    required this.icon,
  });

  final String name;
  final String role;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 23,
          backgroundColor: const Color(0xFFE8F2EA),
          foregroundColor: AppColors.primary,
          child: Icon(icon),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                role,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.label,
    required this.completed,
    required this.value,
  });

  final String label;
  final bool completed;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          completed ? Icons.check_circle : Icons.radio_button_unchecked,
          color: completed ? AppColors.success : AppColors.textSecondary,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
