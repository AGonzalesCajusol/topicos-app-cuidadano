import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';

import '../../programming/presentation/widgets/programming_card.dart';
import '../../programming/presentation/widgets/programming_feedback.dart';

import '../../zone/data/models/citizen_location.dart';
import '../../zone/data/services/citizen_location_service.dart';

import '../application/tracking_controller.dart';
import '../data/models/tracking_models.dart';
import 'widgets/tracking_map.dart';

class CitizenTrackingPage extends StatefulWidget {
  const CitizenTrackingPage({
    super.key,
    required this.programmingId,
    required this.createController,
    this.locationService,
    this.showTiles = true,
  });

  final int programmingId;
  final TrackingController Function(int) createController;
  final CitizenLocationService? locationService;
  final bool showTiles;

  @override
  State<CitizenTrackingPage> createState() => _CitizenTrackingPageState();
}

class _CitizenTrackingPageState extends State<CitizenTrackingPage>
    with WidgetsBindingObserver {
  late final TrackingController _controller;

  CitizenLocation? _citizenLocation;

  String? _locationError;

  bool _locating = false;
  bool _foreground = true;
  bool _visibilityScheduled = false;

  int _mapRevision = 0;

  @override
  void initState() {
    super.initState();

    _controller = widget.createController(widget.programmingId);

    final lifecycle = WidgetsBinding.instance.lifecycleState;

    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;

    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;

    setState(() {
      _foreground = state == AppLifecycleState.resumed;
    });

    if (!_foreground) {
      unawaited(_controller.setVisible(false));
    } else {
      _scheduleVisibility();
    }
  }

  void _scheduleVisibility() {
    if (_visibilityScheduled) return;

    _visibilityScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _visibilityScheduled = false;

      if (!mounted) return;

      final visible = _foreground && ModalRoute.of(context)?.isCurrent == true;

      if (_controller.isVisible != visible) {
        unawaited(_controller.setVisible(visible));
      }
    });
  }

  Future<void> _locateCitizen() async {
    final service = widget.locationService;

    if (_locating ||
        service == null ||
        !_controller.isVisible ||
        _controller.accessLost) {
      return;
    }

    setState(() {
      _locating = true;
      _locationError = null;
      _citizenLocation = null;
    });

    try {
      final location = await service.getCurrentLocation();

      if (!mounted || _controller.accessLost) return;

      if (ModalRoute.of(context)?.isCurrent != true) {
        return;
      }

      setState(() {
        _citizenLocation = location;
        _mapRevision++;
      });
    } on CitizenLocationException catch (error) {
      if (!mounted || _controller.accessLost) return;

      setState(() {
        _locationError = error.message;
      });
    } catch (_) {
      if (!mounted || _controller.accessLost) return;

      setState(() {
        _locationError = 'No pudimos obtener tu ubicación.';
      });
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Registrar dependencia para detectar cambios de ruta.
    final isCurrent = ModalRoute.of(context)?.isCurrent == true;

    if (_controller.isVisible != (_foreground && isCurrent)) {
      _scheduleVisibility();
    }

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Seguimiento'),
            actions: [
              IconButton(
                tooltip: 'Actualizar seguimiento',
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
      return const ProgrammingFeedback(
        title: 'Seguimiento no disponible',
        message: 'Tu sesión o zona ha cambiado.',
        icon: Icons.lock_outline,
      );
    }

    if (_controller.error != null) {
      return ProgrammingFeedback(
        title: 'No pudimos actualizar el seguimiento',
        message: _controller.error!.message,
        icon: Icons.cloud_off_outlined,
        onRetry: _controller.canRequest ? _controller.refresh : null,
      );
    }

    final tracking = _controller.result;

    if (tracking == null) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final state = tracking.state;

    final stateTitle = switch (state) {
      TrackingState.pending => 'Servicio pendiente',
      TrackingState.waitingLocation => 'Esperando ubicación',
      TrackingState.live => 'En recorrido',
      TrackingState.stale => 'Última ubicación registrada',
      TrackingState.finished => 'Servicio finalizado',
    };

    final stateMessage = switch (state) {
      TrackingState.pending =>
        'El servicio todavía no ha comenzado. '
            'Actualiza para consultar su estado.',
      TrackingState.waitingLocation =>
        'El recorrido inició, pero todavía no se han '
            'registrado coordenadas GPS.',
      TrackingState.live =>
        'Consulta la posición registrada del vehículo '
            'y su trayectoria.',
      TrackingState.stale =>
        'Han transcurrido más de dos minutos desde '
            'el último punto registrado. El vehículo podría '
            'estar detenido o no haber enviado una nueva posición.',
      TrackingState.finished =>
        'El recorrido ha terminado. La actualización '
            'automática se ha detenido.',
    };

    final stateColor = switch (state) {
      TrackingState.stale => AppColors.warning,
      TrackingState.pending => AppColors.textSecondary,
      _ => AppColors.primary,
    };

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
              const Text(
                'SEGUIMIENTO DE RECOLECCIÓN',
                style: TextStyle(
                  color: Color(0xFFDCFCE7),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                tracking.programming.zoneName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                '${tracking.programming.vehicle ?? "Vehículo no disponible"}'
                ' · ${tracking.programming.plate ?? "Sin placa"}',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  state == TrackingState.stale
                      ? Icons.warning_amber_rounded
                      : Icons.info_outline,
                  color: stateColor,
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stateTitle,
                        style: TextStyle(
                          color: stateColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        stateMessage,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        const Text(
          'Mapa del recorrido',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),

        const SizedBox(height: 12),

        TrackingMap(
          key: ValueKey(_mapRevision),
          tracking: tracking,
          citizenLocation: _citizenLocation,
          showTiles: widget.showTiles,
        ),

        const SizedBox(height: 12),

        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            _legend(
              Icons.local_shipping,
              tracking.isStale ? AppColors.warning : AppColors.primary,
              'Vehículo',
            ),
            _legend(Icons.my_location, const Color(0xFF2563EB), 'Mi ubicación'),
            _legend(Icons.route, AppColors.primary, 'Trayectoria'),
            if (tracking.route.length > 1)
              _legend(
                Icons.flag_rounded,
                const Color(0xFF15803D),
                tracking.routeTruncated ? 'Inicio visible' : 'Inicio',
              ),
          ],
        ),

        const SizedBox(height: 10),

        Text(
          tracking.route.isEmpty
              ? 'Todavía no hay puntos GPS para dibujar el recorrido. El perímetro se muestra solo como referencia.'
              : 'El mapa prioriza el recorrido GPS del vehículo. El perímetro del sector queda como referencia.',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),

        if (tracking.routeTruncated) ...[
          const SizedBox(height: 8),
          const Text(
            'Se muestran únicamente los últimos 500 puntos.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],

        const SizedBox(height: 12),

        if (widget.locationService != null)
          OutlinedButton.icon(
            key: const ValueKey('tracking-citizen-location'),
            onPressed: _locating ? null : _locateCitizen,
            icon: const Icon(Icons.my_location),
            label: Text(
              _locating ? 'Obteniendo ubicación...' : 'Mostrar mi ubicación',
            ),
          ),

        if (_locationError != null)
          Text(_locationError!, style: const TextStyle(color: AppColors.error)),

        if (_citizenLocation != null)
          Text(
            'Última posición personal obtenida. '
            'Precisión: ${_citizenLocation!.accuracy.toStringAsFixed(1)} m.',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),

        const SizedBox(height: 24),

        ProgrammingCard(programming: tracking.programming),

        const SizedBox(height: 16),

        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Información GPS',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),

                const SizedBox(height: 16),

                Text(
                  'Última posición: '
                  '${_formatTime(tracking.latestLocation?.recordedAt)}',
                ),

                const SizedBox(height: 8),

                Text(
                  'Antigüedad al consultar: '
                  '${_formatAge(tracking.locationAgeSeconds)}',
                ),

                const SizedBox(height: 8),

                Text('Puntos mostrados: ${tracking.pointCount}'),

                const SizedBox(height: 8),

                Text(
                  'Precisión del vehículo: '
                  '${tracking.latestLocation?.accuracy?.toStringAsFixed(1) ?? "No disponible"}'
                  '${tracking.latestLocation?.accuracy != null ? " m" : ""}',
                ),

                const Divider(height: 28),

                Row(
                  children: [
                    Icon(
                      Icons.refresh,
                      color: _controller.isPolling
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        _controller.isPolling
                            ? 'Actualización automática cada 15 segundos'
                            : 'Actualización manual',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),
      ],
    );
  }

  Widget _legend(IconData icon, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  String _formatTime(DateTime? value) {
    if (value == null) return 'No disponible';

    final lima = value.toUtc().subtract(const Duration(hours: 5));

    final hour = lima.hour.toString().padLeft(2, '0');
    final minute = lima.minute.toString().padLeft(2, '0');
    final second = lima.second.toString().padLeft(2, '0');

    return '$hour:$minute:$second';
  }

  String _formatAge(int? seconds) {
    if (seconds == null) return 'No disponible';

    if (seconds < 60) return '$seconds segundos';

    return '${seconds ~/ 60} min ${seconds % 60} s';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _controller.dispose();

    super.dispose();
  }
}
