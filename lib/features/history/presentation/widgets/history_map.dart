import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../tracking/data/models/tracking_models.dart';

class HistoryMap extends StatefulWidget {
  const HistoryMap({
    super.key,
    required this.perimeter,
    required this.route,
    this.showTiles = true,
  });

  final List<LatLng> perimeter;
  final List<TrackingPoint> route;
  final bool showTiles;

  @override
  State<HistoryMap> createState() => _HistoryMapState();
}

class _HistoryMapState extends State<HistoryMap> {
  final MapController _mapController = MapController();

  List<LatLng> get _routePositions =>
      widget.route.map((point) => point.position).toList(growable: false);

  // Cuando existen coordenadas GPS, el encuadre debe seguirlas y no alejarse
  // para mostrar todo el polígono de la zona.
  List<LatLng> get _focusPoints {
    final route = _routePositions;
    if (route.isNotEmpty) return route;
    return widget.perimeter;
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
    } else {
      _mapController.move(points.first, 16);
    }
  }

  @override
  Widget build(BuildContext context) {
    final positions = _routePositions;
    final focusPoints = _focusPoints;
    final allPoints = [...widget.perimeter, ...positions];

    if (allPoints.isEmpty) {
      return const SizedBox(
        height: 220,
        child: Center(child: Text('No hay información geográfica disponible.')),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 370,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: focusPoints.first,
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

                if (widget.perimeter.length >= 4)
                  PolygonLayer(
                    polygons: [
                      Polygon(
                        points: widget.perimeter,
                        color: const Color(0x12166534),
                        borderColor: AppColors.primary.withValues(alpha: 0.45),
                        borderStrokeWidth: 1.2,
                      ),
                    ],
                  ),

                if (positions.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: positions,
                        color: AppColors.primary,
                        strokeWidth: 6,
                      ),
                    ],
                  ),

                if (positions.isNotEmpty)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: positions.first,
                        width: 38,
                        height: 38,
                        child: _marker(
                          Icons.play_arrow_rounded,
                          const Color(0xFF15803D),
                          'Inicio del recorrido',
                        ),
                      ),
                      if (positions.length > 1)
                        Marker(
                          point: positions.last,
                          width: 42,
                          height: 42,
                          child: _marker(
                            Icons.flag_rounded,
                            AppColors.textPrimary,
                            'Último punto GPS',
                          ),
                        ),
                    ],
                  ),
              ],
            ),

            Positioned(
              top: 12,
              right: 12,
              child: _HistoryMapControls(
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
                    color: Colors.white,
                    padding: const EdgeInsets.all(5),
                    child: const Text(
                      '© OpenStreetMap contributors\n'
                      'openstreetmap.org/copyright',
                      style: TextStyle(fontSize: 9),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _marker(IconData icon, Color color, String label) {
    return Tooltip(
      message: label,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 6),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 21),
      ),
    );
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }
}

class _HistoryMapControls extends StatelessWidget {
  const _HistoryMapControls({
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
