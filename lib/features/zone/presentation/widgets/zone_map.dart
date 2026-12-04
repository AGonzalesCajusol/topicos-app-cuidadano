import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/citizen_location.dart';
import '../../data/models/zone_models.dart';

class ZoneMap extends StatefulWidget {
  const ZoneMap({
    super.key,
    required this.zones,
    this.perimeter = const [],
    this.location,
    this.selectedZoneId,
    this.showTiles = true,
  });

  final List<ZoneModel> zones;
  final List<LatLng> perimeter;
  final CitizenLocation? location;
  final int? selectedZoneId;
  final bool showTiles;

  @override
  State<ZoneMap> createState() => _ZoneMapState();
}

class _ZoneMapState extends State<ZoneMap> {
  final MapController _mapController = MapController();

  List<LatLng> get _points {
    final validZones = widget.zones.where((zone) => zone.hasPerimeter);
    final position = widget.location == null
        ? null
        : LatLng(
            widget.location!.latitude,
            widget.location!.longitude,
          );

    return [
      for (final zone in validZones) ...zone.perimeter,
      if (widget.perimeter.length >= 4) ...widget.perimeter,
      ?position,
    ];
  }

  void _zoom(double change) {
    final camera = _mapController.camera;
    final zoom = (camera.zoom + change).clamp(3.0, 19.0).toDouble();
    _mapController.move(camera.center, zoom);
  }

  void _centerArea() {
    final points = _points;
    if (points.isEmpty) return;

    if (points.length > 1) {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: const EdgeInsets.all(36),
          maxZoom: 17,
        ),
      );
    } else {
      _mapController.move(points.first, 15);
    }
  }

  @override
  Widget build(BuildContext context) {
    final validZones = widget.zones.where((zone) => zone.hasPerimeter).toList();
    final position = widget.location == null
        ? null
        : LatLng(
            widget.location!.latitude,
            widget.location!.longitude,
          );
    final points = _points;

    if (points.isEmpty) {
      return Container(
        height: 220,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F2EA),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.map_outlined, size: 48, color: AppColors.primary),
            SizedBox(height: 12),
            Text('No hay un perímetro disponible.'),
          ],
        ),
      );
    }

    final mapKey = points
        .map((point) => '${point.latitude},${point.longitude}')
        .join(';');

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 310,
        child: Stack(
          children: [
            FlutterMap(
              key: ValueKey(mapKey),
              mapController: _mapController,
              options: MapOptions(
                initialCenter: position ?? points.first,
                initialZoom: 15,
                minZoom: 3,
                maxZoom: 19,
                initialCameraFit: points.length > 1
                    ? CameraFit.bounds(
                        bounds: LatLngBounds.fromPoints(points),
                        padding: const EdgeInsets.all(36),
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

                PolygonLayer(
                  polygons: [
                    if (widget.perimeter.length >= 4)
                      Polygon(
                        points: widget.perimeter,
                        color: const Color(0x40166534),
                        borderColor: AppColors.primary,
                        borderStrokeWidth: 2,
                      ),
                    for (final zone in validZones)
                      Polygon(
                        points: zone.perimeter,
                        color: zone.id == widget.selectedZoneId
                            ? const Color(0x40166534)
                            : const Color(0x30F59E0B),
                        borderColor: zone.id == widget.selectedZoneId
                            ? AppColors.primary
                            : AppColors.warning,
                        borderStrokeWidth: 2,
                      ),
                  ],
                ),

                if (position != null && widget.location!.hasValidAccuracy)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: position,
                        radius: widget.location!.accuracy,
                        useRadiusInMeter: true,
                        color: const Color(0x302563EB),
                        borderColor: const Color(0x802563EB),
                        borderStrokeWidth: 1,
                      ),
                    ],
                  ),

                if (position != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: position,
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
                    ],
                  ),
              ],
            ),

            Positioned(
              top: 12,
              right: 12,
              child: _ZoneMapControls(
                onZoomIn: () => _zoom(1),
                onZoomOut: () => _zoom(-1),
                onCenter: _centerArea,
              ),
            ),

            if (widget.showTiles)
              Positioned(
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: Container(
                    color: const Color(0xEEFFFFFF),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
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

class _ZoneMapControls extends StatelessWidget {
  const _ZoneMapControls({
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
            tooltip: 'Centrar área',
            visualDensity: VisualDensity.compact,
            onPressed: onCenter,
            icon: const Icon(Icons.center_focus_strong_rounded),
          ),
        ],
      ),
    );
  }
}
