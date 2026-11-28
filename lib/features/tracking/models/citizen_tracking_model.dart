import '../../../core/errors/json_contract_exception.dart';

class CitizenTrackingModel {
  const CitizenTrackingModel({required this.programmingId, required this.vehicle, required this.location, required this.lastSeenAt, required this.ageSeconds, required this.isStale, required this.isLowAccuracy, required this.routeStarted});

  final int programmingId;
  final CitizenTrackingVehicle vehicle;
  final CitizenTrackingLocation? location;
  final DateTime? lastSeenAt;
  final int? ageSeconds;
  final bool? isStale;
  final bool? isLowAccuracy;
  final bool routeStarted;

  factory CitizenTrackingModel.fromJson(Map<String, dynamic> json) => CitizenTrackingModel(
        programmingId: jsonInt(json['programming_id'], 'programming_id'),
        vehicle: CitizenTrackingVehicle.fromJson(jsonObject(json['vehicle'], 'vehicle')),
        location: json['location'] == null ? null : CitizenTrackingLocation.fromJson(jsonObject(json['location'], 'location')),
        lastSeenAt: jsonNullableDate(json['last_seen_at'], 'last_seen_at'),
        ageSeconds: jsonNullableInt(json['age_seconds'], 'age_seconds'),
        isStale: jsonNullableBool(json['is_stale'], 'is_stale'),
        isLowAccuracy: jsonNullableBool(json['is_low_accuracy'], 'is_low_accuracy'),
        routeStarted: json['route_started'] == null ? false : jsonBool(json['route_started'], 'route_started'),
      );
}

class CitizenTrackingVehicle {
  const CitizenTrackingVehicle({required this.id, required this.name, required this.plate});

  final int? id;
  final String? name;
  final String? plate;

  factory CitizenTrackingVehicle.fromJson(Map<String, dynamic> json) => CitizenTrackingVehicle(id: jsonNullableInt(json['id'], 'vehicle.id'), name: jsonNullableString(json['name'], 'vehicle.name'), plate: jsonNullableString(json['plate'], 'vehicle.plate'));
}

class CitizenTrackingLocation {
  const CitizenTrackingLocation({required this.latitude, required this.longitude, required this.accuracy, required this.recordedAt});

  final double latitude;
  final double longitude;
  final double? accuracy;
  final DateTime? recordedAt;

  factory CitizenTrackingLocation.fromJson(Map<String, dynamic> json) => CitizenTrackingLocation(
        latitude: jsonDouble(json['latitude'], 'location.latitude'),
        longitude: jsonDouble(json['longitude'], 'location.longitude'),
        accuracy: jsonNullableDouble(json['accuracy'], 'location.accuracy'),
        recordedAt: jsonNullableDate(json['recorded_at'], 'location.recorded_at'),
      );
}
