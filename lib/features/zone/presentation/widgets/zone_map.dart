import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/citizen_location.dart';
import '../../data/models/zone_models.dart';

class ZoneMap extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final validZones = zones.where((zone) => zone.hasPerimeter).toList();

    final position = location == null
        ? null
        : LatLng(location!.latitude, location!.longitude);

    final points = <LatLng>[
      for (final zone in validZones) ...zone.perimeter,
      if (perimeter.length >= 4) ...perimeter,
      ?position,
    ];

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
        height: 280,
        child: Stack(
          children: [
            FlutterMap(
              key: ValueKey(mapKey),
              options: MapOptions(
                initialCenter: position ?? points.first,
                initialZoom: 15,
                minZoom: 3,
                maxZoom: 19,
                initialCameraFit: points.length > 1
                    ? CameraFit.bounds(
                        bounds: LatLngBounds.fromPoints(points),
                        padding: const EdgeInsets.all(28),
                        maxZoom: 17,
                      )
                    : null,
              ),
              children: [
                if (showTiles)
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.topicos.ciudadano',
                  ),

                PolygonLayer(
                  polygons: [
                    if (perimeter.length >= 4)
                      Polygon(
                        points: perimeter,
                        color: const Color(0x40166534),
                        borderColor: AppColors.primary,
                        borderStrokeWidth: 2,
                      ),
                    for (final zone in validZones)
                      Polygon(
                        points: zone.perimeter,
                        color: zone.id == selectedZoneId
                            ? const Color(0x40166534)
                            : const Color(0x30F59E0B),
                        borderColor: zone.id == selectedZoneId
                            ? AppColors.primary
                            : AppColors.warning,
                        borderStrokeWidth: 2,
                      ),
                  ],
                ),

                if (position != null && location!.hasValidAccuracy)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: position,
                        radius: location!.accuracy,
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

            if (showTiles)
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
}
