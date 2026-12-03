import 'package:latlong2/latlong.dart';

import '../../../../core/network/api_exception.dart';
import 'citizen_location.dart';

Never invalidZoneResponse() {
  throw const ApiException(
    type: ApiErrorType.invalidResponse,
    message: 'No se pudo interpretar la información de la zona.',
  );
}

Map<String, dynamic> zoneJson(Object? value) {
  if (value is! Map<String, dynamic>) {
    invalidZoneResponse();
  }
  return value;
}

int zoneInteger(Object? value) {
  if (value is! int || value <= 0) {
    invalidZoneResponse();
  }
  return value;
}

String zoneString(Object? value) {
  if (value is! String || value.trim().isEmpty) {
    invalidZoneResponse();
  }
  return value;
}

double zoneNumber(Object? value) {
  if (value is! num || !value.isFinite) {
    invalidZoneResponse();
  }
  return value.toDouble();
}

void requireZoneSuccess(Map<String, dynamic> json) {
  if (json['success'] != true) {
    invalidZoneResponse();
  }
}

class ZoneModel {
  const ZoneModel._({
    required this.id,
    required this.name,
    required this.description,
    required this.districtId,
    required this.perimeter,
  });

  final int id;
  final String name;
  final String? description;
  final int districtId;
  final List<LatLng> perimeter;

  bool get hasPerimeter => perimeter.length >= 4;

  factory ZoneModel.fromJson(Object? value) {
    final json = zoneJson(value);
    final description = json['description'];

    if (description != null && description is! String) {
      invalidZoneResponse();
    }

    if (!json.containsKey('perimeter')) {
      invalidZoneResponse();
    }

    return ZoneModel._(
      id: zoneInteger(json['id']),
      name: zoneString(json['name']),
      description: description as String?,
      districtId: zoneInteger(json['district_id']),
      perimeter: _parsePerimeter(json['perimeter']),
    );
  }

  static List<LatLng> _parsePerimeter(Object? value) {
    if (value == null) {
      return const [];
    }

    final json = zoneJson(value);
    final coordinates = json['coordinates'];

    if (json['type'] != 'Polygon' ||
        coordinates is! List ||
        coordinates.length != 1) {
      invalidZoneResponse();
    }

    final ring = coordinates.first;

    if (ring is! List || ring.length < 4) {
      invalidZoneResponse();
    }

    final points = <LatLng>[];

    for (final coordinate in ring) {
      if (coordinate is! List || coordinate.length != 2) {
        invalidZoneResponse();
      }

      final longitude = zoneNumber(coordinate[0]);
      final latitude = zoneNumber(coordinate[1]);

      if (latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        invalidZoneResponse();
      }

      points.add(LatLng(latitude, longitude));
    }

    if (points.first.latitude != points.last.latitude ||
        points.first.longitude != points.last.longitude) {
      invalidZoneResponse();
    }

    return List.unmodifiable(points);
  }
}

class ZoneAssignmentModel {
  const ZoneAssignmentModel._({
    required this.id,
    required this.zoneId,
    required this.location,
    required this.assignedAt,
    required this.assignmentMethod,
  });

  final int id;
  final int zoneId;
  final CitizenLocation? location;
  final DateTime assignedAt;
  final String assignmentMethod;

  bool get isManual => assignmentMethod == 'manual';

  factory ZoneAssignmentModel.fromJson(Object? value) {
    final json = zoneJson(value);

    final rawMethod = json['assignment_method'] ?? 'gps';

    if (rawMethod is! String || (rawMethod != 'gps' && rawMethod != 'manual')) {
      invalidZoneResponse();
    }

    final method = rawMethod;
    final latitude = json['latitude'];
    final longitude = json['longitude'];
    final accuracy = json['accuracy'];

    CitizenLocation? location;

    if (method == 'gps') {
      location = CitizenLocation(
        latitude: zoneNumber(latitude),
        longitude: zoneNumber(longitude),
        accuracy: zoneNumber(accuracy),
      );

      if (!location.hasValidCoordinates || !location.hasValidAccuracy) {
        invalidZoneResponse();
      }
    } else if (latitude != null || longitude != null || accuracy != null) {
      invalidZoneResponse();
    }

    final assignedAt = DateTime.tryParse(zoneString(json['assigned_at']));

    if (assignedAt == null) {
      invalidZoneResponse();
    }

    return ZoneAssignmentModel._(
      id: zoneInteger(json['id']),
      zoneId: zoneInteger(json['zone_id']),
      location: location,
      assignedAt: assignedAt,
      assignmentMethod: method,
    );
  }
}

enum ZoneDetectionStatus { detected, outside, ambiguous }

class ZoneDetectionModel {
  const ZoneDetectionModel._({
    required this.status,
    required this.message,
    required this.location,
    required this.zone,
    required this.matches,
    required this.canConfirm,
  });

  final ZoneDetectionStatus status;
  final String message;
  final CitizenLocation location;
  final ZoneModel? zone;
  final List<ZoneModel> matches;
  final bool canConfirm;

  factory ZoneDetectionModel.fromJson(Object? value) {
    final json = zoneJson(value);
    requireZoneSuccess(json);

    final status = switch (json['status']) {
      'detected' => ZoneDetectionStatus.detected,
      'outside' => ZoneDetectionStatus.outside,
      'ambiguous' => ZoneDetectionStatus.ambiguous,
      _ => invalidZoneResponse(),
    };

    final position = zoneJson(json['location']);

    final location = CitizenLocation(
      latitude: zoneNumber(position['latitude']),
      longitude: zoneNumber(position['longitude']),
      accuracy: zoneNumber(position['accuracy']),
    );

    final rawMatches = json['matches'];
    final canConfirm = json['can_confirm'];

    if (rawMatches is! List ||
        canConfirm is! bool ||
        !location.hasValidCoordinates ||
        !location.hasAcceptableAccuracy ||
        !json.containsKey('zone')) {
      invalidZoneResponse();
    }

    final matches = rawMatches.map(ZoneModel.fromJson).toList(growable: false);

    final zone = json['zone'] == null ? null : ZoneModel.fromJson(json['zone']);

    if (matches.any((item) => !item.hasPerimeter)) {
      invalidZoneResponse();
    }

    if (matches.map((item) => item.id).toSet().length != matches.length) {
      invalidZoneResponse();
    }

    switch (status) {
      case ZoneDetectionStatus.detected:
        if (!canConfirm ||
            zone == null ||
            !zone.hasPerimeter ||
            matches.length != 1 ||
            matches.first.id != zone.id) {
          invalidZoneResponse();
        }
      case ZoneDetectionStatus.outside:
        if (canConfirm || zone != null || matches.isNotEmpty) {
          invalidZoneResponse();
        }
      case ZoneDetectionStatus.ambiguous:
        if (canConfirm || zone != null || matches.length < 2) {
          invalidZoneResponse();
        }
    }

    return ZoneDetectionModel._(
      status: status,
      message: zoneString(json['message']),
      location: location,
      zone: zone,
      matches: List.unmodifiable(matches),
      canConfirm: canConfirm,
    );
  }
}

class CurrentZoneModel {
  const CurrentZoneModel._({required this.zone, required this.assignment});

  final ZoneModel? zone;
  final ZoneAssignmentModel? assignment;

  factory CurrentZoneModel.fromConfirmation(ZoneConfirmationModel result) {
    return CurrentZoneModel._(zone: result.zone, assignment: result.assignment);
  }

  factory CurrentZoneModel.fromJson(Object? value) {
    final json = zoneJson(value);
    requireZoneSuccess(json);

    if (!json.containsKey('zone') || !json.containsKey('assignment')) {
      invalidZoneResponse();
    }

    final zone = json['zone'] == null ? null : ZoneModel.fromJson(json['zone']);

    final assignment = json['assignment'] == null
        ? null
        : ZoneAssignmentModel.fromJson(json['assignment']);

    if (assignment != null && assignment.zoneId != zone?.id) {
      invalidZoneResponse();
    }

    return CurrentZoneModel._(zone: zone, assignment: assignment);
  }
}

enum ZoneConfirmationStatus { assigned, changed, unchanged }

class ZoneConfirmationModel {
  const ZoneConfirmationModel._({
    required this.status,
    required this.message,
    required this.zone,
    required this.assignment,
  });

  final ZoneConfirmationStatus status;
  final String message;
  final ZoneModel zone;
  final ZoneAssignmentModel assignment;

  factory ZoneConfirmationModel.fromJson(Object? value) {
    final json = zoneJson(value);
    requireZoneSuccess(json);

    final status = switch (json['status']) {
      'assigned' => ZoneConfirmationStatus.assigned,
      'changed' => ZoneConfirmationStatus.changed,
      'unchanged' => ZoneConfirmationStatus.unchanged,
      _ => invalidZoneResponse(),
    };

    final zone = ZoneModel.fromJson(json['zone']);

    final assignment = ZoneAssignmentModel.fromJson(json['assignment']);

    if (zoneInteger(json['zone_id']) != zone.id ||
        assignment.zoneId != zone.id ||
        !zone.hasPerimeter) {
      invalidZoneResponse();
    }

    return ZoneConfirmationModel._(
      status: status,
      message: zoneString(json['message']),
      zone: zone,
      assignment: assignment,
    );
  }
}
