import 'package:latlong2/latlong.dart';

import 'programming_models.dart';

class ProgrammingDetailModel {
  const ProgrammingDetailModel._({
    required this.programming,
    required this.driver,
    required this.helpers,
    required this.perimeter,
  });

  final ProgrammingModel programming;

  final String? driver;
  final List<String> helpers;
  final List<LatLng> perimeter;

  int get id => programming.id;
  int get zoneId => programming.zoneId;

  bool get hasPerimeter => perimeter.length >= 4;

  bool get isActive => programming.isActive;
  bool get isFinished => programming.isFinished;

  factory ProgrammingDetailModel.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['success'] != true ||
        value['timezone'] != 'America/Lima') {
      invalidProgrammingResponse();
    }

    final data = value['data'];

    if (data is! Map<String, dynamic> ||
        !data.containsKey('driver') ||
        !data.containsKey('helpers') ||
        !data.containsKey('perimeter')) {
      invalidProgrammingResponse();
    }

    final driver = data['driver'];

    if (driver != null && (driver is! String || driver.trim().isEmpty)) {
      invalidProgrammingResponse();
    }

    final rawHelpers = data['helpers'];

    if (rawHelpers is! List) {
      invalidProgrammingResponse();
    }

    final helpers = <String>[];

    for (final helper in rawHelpers) {
      if (helper is! String || helper.trim().isEmpty) {
        invalidProgrammingResponse();
      }

      helpers.add(helper.trim());
    }

    return ProgrammingDetailModel._(
      programming: ProgrammingModel.fromJson(data),
      driver: (driver as String?)?.trim(),
      helpers: List.unmodifiable(helpers),
      perimeter: List.unmodifiable(_parsePerimeter(data['perimeter'])),
    );
  }

  static List<LatLng> _parsePerimeter(Object? value) {
    if (value is! Map<String, dynamic> || value['type'] != 'Polygon') {
      return const [];
    }

    final coordinates = value['coordinates'];

    if (coordinates is! List || coordinates.length != 1) {
      return const [];
    }

    final ring = coordinates.first;

    if (ring is! List || ring.length < 4) {
      return const [];
    }

    final points = <LatLng>[];

    for (final coordinate in ring) {
      if (coordinate is! List || coordinate.length != 2) {
        return const [];
      }

      final longitude = coordinate[0];
      final latitude = coordinate[1];

      if (longitude is! num ||
          latitude is! num ||
          !longitude.isFinite ||
          !latitude.isFinite ||
          longitude < -180 ||
          longitude > 180 ||
          latitude < -90 ||
          latitude > 90) {
        return const [];
      }

      points.add(LatLng(latitude.toDouble(), longitude.toDouble()));
    }

    final first = points.first;
    final last = points.last;

    if (first.latitude != last.latitude || first.longitude != last.longitude) {
      return const [];
    }

    final distinctPoints = points
        .map((point) => (point.latitude, point.longitude))
        .toSet();

    if (distinctPoints.length < 3) {
      return const [];
    }

    return points;
  }
}
