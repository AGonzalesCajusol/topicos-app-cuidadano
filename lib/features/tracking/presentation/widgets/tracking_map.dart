import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../zone/data/models/citizen_location.dart';
import '../../data/models/tracking_models.dart';

class TrackingMap extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final latest = tracking.latestLocation;

    final citizen = citizenLocation == null
        ? null
        : LatLng(citizenLocation!.latitude, citizenLocation!.longitude);

    final points = <LatLng>[
      ...tracking.perimeter,
      ...tracking.routePositions,
      ?citizen,
    ];

    if (points.isEmpty) {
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
        height: 340,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: latest?.position ?? points.first,
                initialZoom: 16,
                minZoom: 3,
                maxZoom: 19,
                initialCameraFit: points.length > 1
                    ? CameraFit.bounds(
                        bounds: LatLngBounds.fromPoints(points),
                        padding: const EdgeInsets.all(35),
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

                if (tracking.perimeter.length >= 4)
                  PolygonLayer(
                    polygons: [
                      Polygon(
                        points: tracking.perimeter,
                        color: const Color(0x25166534),
                        borderColor: AppColors.primary,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),

                if (tracking.route.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: tracking.routePositions,
                        strokeWidth: 4,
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
                        radius: citizenLocation!.accuracy,
                        useRadiusInMeter: true,
                        color: const Color(0x302563EB),
                        borderColor: const Color(0x802563EB),
                        borderStrokeWidth: 1,
                      ),
                    ],
                  ),

                MarkerLayer(
                  markers: [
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

            if (showTiles)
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
}
