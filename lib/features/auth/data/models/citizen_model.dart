import '../../../../core/network/api_exception.dart';

class CitizenModel {
  const CitizenModel._({
    required this.id,
    required this.dni,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.email,
    required this.zoneId,
  });

  final int id;
  final String dni;
  final String firstName;
  final String lastName;
  final String fullName;
  final String email;
  final int? zoneId;

  bool get hasZone => zoneId != null;

  CitizenModel withZoneId(int? zoneId) {
    return CitizenModel._(
      id: id,
      dni: dni,
      firstName: firstName,
      lastName: lastName,
      fullName: fullName,
      email: email,
      zoneId: zoneId,
    );
  }

  factory CitizenModel.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw _invalidResponse();
    }

    final id = json['id'];
    final zoneId = json['zone_id'];

    if (id is! int || id <= 0) {
      throw _invalidResponse();
    }

    if (!json.containsKey('zone_id')) {
      throw _invalidResponse();
    }

    if (zoneId != null && (zoneId is! int || zoneId <= 0)) {
      throw _invalidResponse();
    }

    final dni = _requiredString(json, 'dni');

    if (!RegExp(r'^[0-9]{8}$').hasMatch(dni)) {
      throw _invalidResponse();
    }

    return CitizenModel._(
      id: id,
      dni: dni,
      firstName: _requiredString(json, 'first_name'),
      lastName: _requiredString(json, 'last_name'),
      fullName: _requiredString(json, 'full_name'),
      email: _requiredString(json, 'email'),
      zoneId: zoneId as int?,
    );
  }

  static String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];

    if (value is! String || value.trim().isEmpty) {
      throw _invalidResponse();
    }

    return value;
  }

  static ApiException _invalidResponse() {
    return const ApiException(
      type: ApiErrorType.invalidResponse,
      message: 'No se pudo interpretar el perfil del ciudadano.',
    );
  }
}
