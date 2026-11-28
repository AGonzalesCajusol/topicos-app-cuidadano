import '../../../core/location/citizen_location_service.dart';
import '../../../core/errors/json_contract_exception.dart';

class CitizenZoneModel {
  const CitizenZoneModel({required this.id, required this.name});

  final int id;
  final String name;

  factory CitizenZoneModel.fromJson(Map<String, dynamic> json) => CitizenZoneModel(id: jsonInt(json['id'], 'zone.id'), name: jsonString(json['name'], 'zone.name'));
}

class CitizenZoneSnapshot {
  const CitizenZoneSnapshot({required this.zone, required this.coordinates, this.assignedAt, this.confirmed = false, this.changed = false, this.requiresConfirmation = false});

  final CitizenZoneModel zone;
  final CitizenLocation coordinates;
  final DateTime? assignedAt;
  final bool confirmed;
  final bool changed;
  final bool requiresConfirmation;

  factory CitizenZoneSnapshot.fromCurrentJson(Map<String, dynamic> json) => CitizenZoneSnapshot(
        zone: CitizenZoneModel.fromJson(jsonObject(json['zone'], 'zone')),
        coordinates: _coordinates(json['coordinates']),
        assignedAt: jsonNullableDate(json['assigned_at'], 'assigned_at'),
        confirmed: true,
      );

  factory CitizenZoneSnapshot.fromDetectionJson(Map<String, dynamic> json) => CitizenZoneSnapshot(
        zone: CitizenZoneModel.fromJson(jsonObject(json['zone'], 'zone')),
        coordinates: _coordinates(json['coordinates']),
        confirmed: json['confirmed'] == null ? false : jsonBool(json['confirmed'], 'confirmed'),
        requiresConfirmation: json['requires_confirmation'] == null ? false : jsonBool(json['requires_confirmation'], 'requires_confirmation'),
      );

  factory CitizenZoneSnapshot.fromConfirmationJson(Map<String, dynamic> json) => CitizenZoneSnapshot(
        zone: CitizenZoneModel.fromJson(jsonObject(json['zone'], 'zone')),
        coordinates: _coordinates(json['coordinates']),
        confirmed: json['confirmed'] == null ? true : jsonBool(json['confirmed'], 'confirmed'),
        changed: json['changed'] == null ? false : jsonBool(json['changed'], 'changed'),
      );
}

CitizenLocation _coordinates(Object? value) {
  final json = jsonObject(value, 'coordinates');
  return CitizenLocation(latitude: jsonDouble(json['latitude'], 'coordinates.latitude'), longitude: jsonDouble(json['longitude'], 'coordinates.longitude'), accuracy: jsonDouble(json['accuracy'], 'coordinates.accuracy'));
}
