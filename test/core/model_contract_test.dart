import 'package:flutter_test/flutter_test.dart';
import 'package:topicos_ciudadano/core/errors/json_contract_exception.dart';
import 'package:topicos_ciudadano/features/auth/models/citizen_auth_model.dart';
import 'package:topicos_ciudadano/features/auth/models/citizen_profile_model.dart';
import 'package:topicos_ciudadano/features/tracking/models/citizen_tracking_model.dart';

Map<String, dynamic> _profile() => {'id': 4, 'dni': '12345678', 'first_name': 'Ana', 'last_name': 'Perez', 'email': 'ana@example.test'};

Map<String, dynamic> _tracking({Object? location = const {'latitude': -12.05, 'longitude': -75.95, 'accuracy': 10, 'recorded_at': '2026-11-20T15:00:00Z'}}) => {
      'programming_id': 7,
      'vehicle': {'id': 2, 'name': 'Recolector', 'plate': 'ABC-123'},
      'location': location,
      'last_seen_at': null,
      'age_seconds': null,
      'is_stale': null,
      'is_low_accuracy': null,
      'route_started': true,
    };

void main() {
  test('modelos de autenticación rechazan campos críticos faltantes o con tipo incorrecto', () {
    expect(() => CitizenProfileModel.fromJson({..._profile()..remove('email')}), throwsA(isA<JsonContractException>()));
    expect(() => CitizenProfileModel.fromJson({..._profile(), 'id': '4'}), throwsA(isA<JsonContractException>()));
    expect(() => CitizenAuthModel.fromJson({'access_token': 123, 'citizen': _profile()}), throwsA(isA<JsonContractException>()));
    expect(() => CitizenAuthModel.fromJson({'access_token': 'token', 'citizen': 'invalid'}), throwsA(isA<JsonContractException>()));
  });

  test('tracking conserva null permitido y rechaza estructuras inválidas', () {
    final noLocation = CitizenTrackingModel.fromJson(_tracking(location: null));
    final noAccuracy = CitizenTrackingModel.fromJson(_tracking(location: {'latitude': -12.05, 'longitude': -75.95, 'accuracy': null, 'recorded_at': null}));
    expect(noLocation.location, isNull);
    expect(noAccuracy.location?.accuracy, isNull);
    expect(() => CitizenTrackingModel.fromJson({..._tracking(), 'vehicle': null}), throwsA(isA<JsonContractException>()));
    expect(() => CitizenTrackingModel.fromJson({..._tracking(), 'programming_id': '7'}), throwsA(isA<JsonContractException>()));
    expect(() => CitizenTrackingModel.fromJson({..._tracking(), 'location': {..._tracking()['location'] as Map<String, dynamic>, 'latitude': 'bad'}}), throwsA(isA<JsonContractException>()));
    expect(() => CitizenTrackingModel.fromJson({..._tracking(), 'location': {..._tracking()['location'] as Map<String, dynamic>, 'recorded_at': 'bad-date'}}), throwsA(isA<JsonContractException>()));
  });
}
