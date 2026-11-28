import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_loading.dart';
import '../models/citizen_tracking_model.dart';
import '../providers/citizen_tracking_provider.dart';

class TrackingPage extends StatefulWidget {
  const TrackingPage({required this.programmingId, required this.provider, super.key});

  final int programmingId;
  final CitizenTrackingProvider provider;

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.provider.start(widget.programmingId);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.provider.start(widget.programmingId);
    } else if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused || state == AppLifecycleState.hidden || state == AppLifecycleState.detached) {
      widget.provider.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.provider.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Seguimiento GPS')),
        body: AnimatedBuilder(animation: widget.provider, builder: (context, _) => _body(context)),
      );

  Widget _body(BuildContext context) {
    final provider = widget.provider;
    if (provider.status == CitizenTrackingStatus.loading) return const AppLoading(message: 'Consultando ubicación');
    if (provider.status == CitizenTrackingStatus.unavailable) return AppErrorState(title: 'Seguimiento no disponible', message: provider.errorMessage);
    if (provider.status == CitizenTrackingStatus.error && provider.tracking == null) return AppErrorState(title: 'No se pudo actualizar', message: provider.errorMessage, onRetry: () => provider.refresh(widget.programmingId));
    if (provider.tracking == null) return const AppErrorState(message: 'No hay información de seguimiento.');

    final tracking = provider.tracking!;
    return RefreshIndicator(
      onRefresh: () => provider.refresh(widget.programmingId),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          AppHeader(title: tracking.vehicle.name ?? 'Recolector', subtitle: tracking.vehicle.plate),
          const SizedBox(height: AppSpacing.lg),
          if (provider.status == CitizenTrackingStatus.error) _Notice(message: provider.errorMessage ?? 'No se pudo actualizar. Mostrando la última ubicación válida.'),
          if (provider.status == CitizenTrackingStatus.stale) const _Notice(message: 'La ubicación está desactualizada.'),
          if (provider.status == CitizenTrackingStatus.lowAccuracy) const _Notice(message: 'La última ubicación tiene precisión baja.'),
          if (provider.status == CitizenTrackingStatus.stale && provider.hasLowAccuracy) const _Notice(message: 'Precisión baja: la ubicación también está desactualizada.'),
          if (tracking.location == null)
            const SizedBox(height: 220, child: AppCard(child: AppErrorState(title: 'Sin ubicación disponible', message: 'El recolector aún no ha enviado una ubicación.')))
          else ...[
            _MapCard(location: tracking.location!),
            const SizedBox(height: AppSpacing.md),
            _TrackingDetails(tracking: tracking),
          ],
        ],
      ),
    );
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({required this.location});

  final CitizenTrackingLocation location;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(location.latitude, location.longitude);
    return SizedBox(
      height: 300,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: FlutterMap(
          options: MapOptions(initialCenter: point, initialZoom: 15, backgroundColor: AppColors.softGreen),
          children: [
            MarkerLayer(markers: [Marker(point: point, width: 54, height: 54, child: const Icon(Icons.directions_bus, size: 42, color: AppColors.primary))]),
          ],
        ),
      ),
    );
  }
}

class _TrackingDetails extends StatelessWidget {
  const _TrackingDetails({required this.tracking});

  final CitizenTrackingModel tracking;

  @override
  Widget build(BuildContext context) {
    final location = tracking.location!;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Última posición', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        _InfoRow(label: 'Antigüedad', value: tracking.ageSeconds == null ? 'No disponible' : '${tracking.ageSeconds} s'),
        _InfoRow(label: 'Precisión GPS', value: location.accuracy == null ? 'No disponible' : '${location.accuracy!.toStringAsFixed(1)} m'),
        _InfoRow(label: 'Actualización', value: location.recordedAt == null ? 'No disponible' : DateFormat('dd/MM/yyyy HH:mm:ss').format(location.recordedAt!.toLocal())),
        _InfoRow(label: 'Coordenadas', value: '${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}'),
      ]),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(children: [Expanded(child: Text(label)), Expanded(flex: 2, child: Text(value, textAlign: TextAlign.right))]),
      );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: AppCard(child: Text(message, style: Theme.of(context).textTheme.bodyMedium)),
      );
}
