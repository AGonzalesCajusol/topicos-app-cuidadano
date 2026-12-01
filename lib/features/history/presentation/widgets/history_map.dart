import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../tracking/data/models/tracking_models.dart';

class HistoryMap extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final positions = route.map((point) => point.position).toList();

    final points = [...perimeter, ...positions];

    if (points.isEmpty) {
      return const SizedBox(
        height: 220,
        child: Center(child: Text('No hay información geográfica disponible.')),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 320,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: points.first,
                initialZoom: 16,
                minZoom: 3,
                maxZoom: 19,
                initialCameraFit: points.length > 1
                    ? CameraFit.bounds(
                        bounds: LatLngBounds.fromPoints(points),
                        padding: const EdgeInsets.all(30),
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

                if (perimeter.length >= 4)
                  PolygonLayer(
                    polygons: [
                      Polygon(
                        points: perimeter,
                        color: const Color(0x25166534),
                        borderColor: AppColors.primary,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),

                if (positions.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: positions,
                        color: AppColors.primary,
                        strokeWidth: 4,
                      ),
                    ],
                  ),

                if (positions.isNotEmpty)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: positions.first,
                        width: 36,
                        height: 36,
                        child: _marker(
                          Icons.radio_button_checked,
                          AppColors.primary,
                          'Primer punto GPS',
                        ),
                      ),

                      if (positions.length > 1)
                        Marker(
                          point: positions.last,
                          width: 36,
                          height: 36,
                          child: _marker(
                            Icons.flag,
                            AppColors.textPrimary,
                            'Último punto GPS mostrado',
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
        ),
        child: Icon(icon, color: Colors.white, size: 19),
      ),
    );
  }
}
