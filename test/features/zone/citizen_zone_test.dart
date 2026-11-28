import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart' hide LocationServiceDisabledException;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:topicos_ciudadano/core/config/api_config.dart';
import 'package:topicos_ciudadano/core/errors/api_exception.dart';
import 'package:topicos_ciudadano/core/location/citizen_location_service.dart';
import 'package:topicos_ciudadano/core/network/citizen_api_client.dart';
import 'package:topicos_ciudadano/core/storage/citizen_storage.dart';
import 'package:topicos_ciudadano/features/zone/models/citizen_zone_model.dart';
import 'package:topicos_ciudadano/features/zone/providers/citizen_zone_provider.dart';
import 'package:topicos_ciudadano/features/zone/repositories/citizen_zone_repository.dart';

class _MemoryStore implements SecureStore {
  @override
  Future<void> delete({required String key}) async {}

  @override
  Future<String?> read({required String key}) async => 'token';

  @override
  Future<void> write({required String key, required String value}) async {}
}

class _FakeReader implements LocationReader {
  _FakeReader({this.enabled = true, this.permission = LocationPermission.whileInUse, this.requestedPermission = LocationPermission.whileInUse, this.position, this.delay = Duration.zero});

  bool enabled;
  LocationPermission permission;
  LocationPermission requestedPermission;
  Position? position;
  Duration delay;
  bool requestCalled = false;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<Position> getCurrentPosition() async {
    await Future<void>.delayed(delay);
    return position!;
  }

  @override
  Future<bool> isServiceEnabled() async => enabled;

  @override
  Future<LocationPermission> requestPermission() async {
    requestCalled = true;
    return requestedPermission;
  }
}

Position _position({double accuracy = 10}) => Position(
      latitude: 0,
      longitude: 0,
      timestamp: DateTime.now(),
      accuracy: accuracy,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

CitizenZoneSnapshot _snapshot({bool confirmed = false}) => CitizenZoneSnapshot(
      zone: const CitizenZoneModel(id: 1, name: 'Centro'),
      coordinates: const CitizenLocation(latitude: 0, longitude: 0, accuracy: 10),
      confirmed: confirmed,
      requiresConfirmation: !confirmed,
    );

class _FakeZoneRepository implements CitizenZoneRepository {
  _FakeZoneRepository({this.detected = true});

  bool detected;
  int confirmCalls = 0;
  CitizenLocation? confirmedLocation;

  @override
  Future<CitizenZoneSnapshot?> getCurrentZone() async => null;

  @override
  Future<CitizenZoneSnapshot?> detectZone(CitizenLocation location) async => detected ? _snapshot() : null;

  @override
  Future<CitizenZoneSnapshot> confirmZone(CitizenLocation location) async {
    confirmCalls++;
    confirmedLocation = location;
    return _snapshot(confirmed: true);
  }
}

void main() {
  group('CitizenLocationService', () {
    test('rechaza GPS desactivado y permisos denegados', () async {
      final disabled = CitizenLocationService(reader: _FakeReader(enabled: false));
      final denied = CitizenLocationService(reader: _FakeReader(permission: LocationPermission.denied, requestedPermission: LocationPermission.denied, position: _position()));
      final permanent = CitizenLocationService(reader: _FakeReader(permission: LocationPermission.deniedForever, position: _position()));

      expect(disabled.getCurrentLocation(), throwsA(isA<LocationServiceDisabledException>()));
      expect(denied.getCurrentLocation(), throwsA(isA<LocationPermissionDeniedException>()));
      expect(permanent.getCurrentLocation(), throwsA(isA<LocationPermissionPermanentlyDeniedException>()));
    });

    test('solicita ubicación una vez y valida precisión máxima', () async {
      final reader = _FakeReader(permission: LocationPermission.denied, position: _position(accuracy: 20));
      final service = CitizenLocationService(reader: reader, maximumAccuracyMeters: 25);
      final location = await service.getCurrentLocation();

      expect(reader.requestCalled, isTrue);
      expect(location.accuracy, 20);
      expect(() => CitizenLocationService(reader: _FakeReader(position: _position(accuracy: 26)), maximumAccuracyMeters: 25).getCurrentLocation(), throwsA(isA<LocationAccuracyException>()));
    });

    test('maneja timeout sin ubicación en segundo plano', () async {
      final service = CitizenLocationService(reader: _FakeReader(position: _position(), delay: const Duration(milliseconds: 20)), timeout: const Duration(milliseconds: 1));
      expect(service.getCurrentLocation(), throwsA(isA<LocationTimeoutException>()));
    });
  });

  group('CitizenZoneRepositoryImpl', () {
    test('envía detección y confirmación sin zone_id', () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final data = request.url.path.endsWith('detectar')
            ? {'success': true, 'confirmed': false, 'requires_confirmation': true, 'data': {'zone': {'id': 1, 'name': 'Centro'}, 'coordinates': {'latitude': 0, 'longitude': 0, 'accuracy': 10}}}
            : {'success': true, 'confirmed': true, 'changed': true, 'data': {'zone': {'id': 1, 'name': 'Centro'}, 'coordinates': {'latitude': 0, 'longitude': 0, 'accuracy': 10}}};
        return http.Response.bytes(utf8.encode(jsonEncode(data)), 200);
      });
      final repository = CitizenZoneRepositoryImpl(CitizenApiClient(config: const ApiConfig(baseUrl: 'https://example.test'), storage: CitizenStorage(store: _MemoryStore()), client: client));
      const location = CitizenLocation(latitude: 0, longitude: 0, accuracy: 10);

      await repository.detectZone(location);
      await repository.confirmZone(location);

      expect(jsonDecode(requests.first.body), {'latitude': 0, 'longitude': 0, 'accuracy': 10});
      expect(jsonDecode(requests[1].body), {'latitude': 0, 'longitude': 0, 'accuracy': 10, 'confirmed': true});
      expect(jsonDecode(requests[1].body), isNot(contains('zone_id')));
    });

    test('conserva 409 del backend', () async {
      final repository = CitizenZoneRepositoryImpl(CitizenApiClient(
        config: const ApiConfig(baseUrl: 'https://example.test'),
        storage: CitizenStorage(store: _MemoryStore()),
        client: MockClient((_) async => http.Response('{"message":"Zonas superpuestas."}', 409)),
      ));

      expect(repository.confirmZone(const CitizenLocation(latitude: 0, longitude: 0, accuracy: 10)), throwsA(isA<ConflictException>()));
    });
  });

  test('provider exige confirmación explícita y evita confirmaciones duplicadas', () async {
    final repository = _FakeZoneRepository();
    final provider = CitizenZoneProvider(
      repository: repository,
      locationService: CitizenLocationService(reader: _FakeReader(position: _position())),
    );

    await provider.detectZone();
    expect(provider.status, CitizenZoneStatus.confirmationRequired);
    expect(repository.confirmCalls, 0);

    await provider.confirmDetectedZone();
    expect(provider.status, CitizenZoneStatus.ready);
    expect(repository.confirmCalls, 1);
    expect(provider.currentZone?.zone.name, 'Centro');

    await provider.confirmDetectedZone();
    expect(repository.confirmCalls, 1);
  });

  test('provider representa detección sin zona y cancelación', () async {
    final repository = _FakeZoneRepository(detected: false);
    final provider = CitizenZoneProvider(repository: repository, locationService: CitizenLocationService(reader: _FakeReader(position: _position())));

    await provider.detectZone();
    expect(provider.status, CitizenZoneStatus.noZone);

    repository.detected = true;
    await provider.detectZone();
    provider.cancelDetection();
    expect(provider.detectedZone, isNull);
    expect(provider.status, CitizenZoneStatus.noZone);
  });
}
