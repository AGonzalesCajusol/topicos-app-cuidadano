import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../zone/data/models/citizen_location.dart';
import '../../data/models/tracking_models.dart';

class TrackingMap extends StatefulWidget {
  const TrackingMap({
    super.key,
    required this.tracking,
    this.citizenLocation,
    this.showTiles = true,
  });

  final TrackingModel tracking;
  final CitizenLocation? citizenLocation;
  final bool showTiles;

  @override
  State<TrackingMap> createState() => _TrackingMapState();
}

class _TrackingMapState extends State<TrackingMap> {
  final MapController _mapController = MapController();

  List<LatLng> get _focusPoints {
    final route = widget.tracking.routePositions;

    // El vehículo y su recorrido tienen prioridad sobre el perímetro completo.
    if (route.isNotEmpty) return route;

    if (widget.tracking.perimeter.isNotEmpty) {
      return widget.tracking.perimeter;
    }

    final citizen = widget.citizenLocation;
    if (citizen != null) {
      return [LatLng(citizen.latitude, citizen.longitude)];
    }

    return const [];
  }

  void _zoom(double change) {
    final camera = _mapController.camera;
    final zoom = (camera.zoom + change).clamp(3.0, 19.0).toDouble();
    _mapController.move(camera.center, zoom);
  }

  void _centerOnRoute() {
    final points = _focusPoints;
    if (points.isEmpty) return;

    if (points.length > 1) {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: const EdgeInsets.all(56),
          maxZoom: 17,
        ),
      );
      return;
    }

    _mapController.move(points.first, 16);
  }

  @override
  Widget build(BuildContext context) {
    final tracking = widget.tracking;
    final latest = tracking.latestLocation;

    final citizen = widget.citizenLocation == null
        ? null
        : LatLng(
            widget.citizenLocation!.latitude,
            widget.citizenLocation!.longitude,
          );

    final focusPoints = _focusPoints;

    if (focusPoints.isEmpty) {
      return Container(
        height: 260,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F2EA),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text('No hay ubicaciones disponibles.'),
      );
    }

    final vehicleColor = tracking.isStale
        ? AppColors.warning
        : AppColors.primary;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 360,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: latest?.position ?? focusPoints.first,
                initialZoom: 16,
                minZoom: 3,
                maxZoom: 19,
                initialCameraFit: focusPoints.length > 1
                    ? CameraFit.bounds(
                        bounds: LatLngBounds.fromPoints(focusPoints),
                        padding: const EdgeInsets.all(56),
                        maxZoom: 17,
                      )
                    : null,
              ),
              children: [
                if (widget.showTiles)
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.topicos.ciudadano',
                  ),

                if (tracking.perimeter.length >= 4)
                  PolygonLayer(
                    polygons: [
                      Polygon(
                        points: tracking.perimeter,
                        color: const Color(0x18166534),
                        borderColor: AppColors.primary.withValues(alpha: 0.65),
                        borderStrokeWidth: 1.5,
                      ),
                    ],
                  ),

                if (tracking.route.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: tracking.routePositions,
                        strokeWidth: 5,
                        color: tracking.isStale
                            ? AppColors.textSecondary
                            : AppColors.primary,
                      ),
                    ],
                  ),

                if (citizen != null)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: citizen,
                        radius: widget.citizenLocation!.accuracy,
                        useRadiusInMeter: true,
                        color: const Color(0x302563EB),
                        borderColor: const Color(0x802563EB),
                        borderStrokeWidth: 1,
                      ),
                    ],
                  ),

                MarkerLayer(
                  markers: [
                    if (tracking.routePositions.length > 1)
                      Marker(
                        point: tracking.routePositions.first,
                        width: 32,
                        height: 32,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF15803D),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 6),
                            ],
                          ),
                          child: const Icon(
                            Icons.flag_rounded,
                            color: Colors.white,
                            size: 17,
                          ),
                        ),
                      ),
                    if (citizen != null)
                      Marker(
                        point: citizen,
                        width: 26,
                        height: 26,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 5),
                            ],
                          ),
                        ),
                      ),

                    if (latest != null)
                      Marker(
                        point: latest.position,
                        width: 48,
                        height: 48,
                        child: Container(
                          decoration: BoxDecoration(
                            color: vehicleColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 7),
                            ],
                          ),
                          child: const Icon(
                            Icons.local_shipping_rounded,
                            color: Colors.white,
                            size: 25,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),

            Positioned(
              top: 12,
              right: 12,
              child: _TrackingMapControls(
                onZoomIn: () => _zoom(1),
                onZoomOut: () => _zoom(-1),
                onCenter: _centerOnRoute,
              ),
            ),

            if (widget.showTiles)
              Positioned(
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: Container(
                    color: const Color(0xEEFFFFFF),
                    padding: const EdgeInsets.all(5),
                    child: const Text(
                      '© OpenStreetMap contributors\n'
                      'openstreetmap.org/copyright',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 9, color: Colors.black87),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }
}

class _TrackingMapControls extends StatelessWidget {
  const _TrackingMapControls({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onCenter,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onCenter;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Acercar',
            visualDensity: VisualDensity.compact,
            onPressed: onZoomIn,
            icon: const Icon(Icons.add_rounded),
          ),
          const Divider(height: 1),
          IconButton(
            tooltip: 'Alejar',
            visualDensity: VisualDensity.compact,
            onPressed: onZoomOut,
            icon: const Icon(Icons.remove_rounded),
          ),
          const Divider(height: 1),
          IconButton(
            tooltip: 'Centrar recorrido',
            visualDensity: VisualDensity.compact,
            onPressed: onCenter,
            icon: const Icon(Icons.center_focus_strong_rounded),
          ),
        ],
      ),
    );
  }
}
