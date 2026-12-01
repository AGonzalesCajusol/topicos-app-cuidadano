import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:topicos_ciudadano/features/zone/data/models/citizen_location.dart';
import 'package:topicos_ciudadano/features/zone/data/services/citizen_location_service.dart';

class FakeLocationGateway implements LocationGateway {
  bool enabled = true;

  LocationPermission permission = LocationPermission.whileInUse;

  LocationPermission requestedPermission = LocationPermission.whileInUse;

  CitizenLocation position = const CitizenLocation(
    latitude: -6.7475,
    longitude: -79.8425,
    accuracy: 12.5,
  );

  Object? failure;

  int permissionRequests = 0;
  int positionRequests = 0;
  int appSettingsRequests = 0;
  int locationSettingsRequests = 0;

  @override
  Future<bool> isServiceEnabled() async => enabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    permissionRequests++;
    return requestedPermission;
  }

  @override
  Future<CitizenLocation> currentPosition() async {
    positionRequests++;

    if (failure != null) {
      throw failure!;
    }

    return position;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsRequests++;
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsRequests++;
    return true;
  }
}

void main() {
  late FakeLocationGateway gateway;
  late CitizenLocationService service;

  setUp(() {
    gateway = FakeLocationGateway();
    service = CitizenLocationService(gateway: gateway);
  });

  Matcher locationError(CitizenLocationError type) {
    return isA<CitizenLocationException>().having(
      (error) => error.type,
      'type',
      type,
    );
  }

  test('obtains a valid GPS location', () async {
    final location = await service.getCurrentLocation();

    expect(location.latitude, -6.7475);
    expect(location.longitude, -79.8425);
    expect(location.accuracy, 12.5);
    expect(gateway.positionRequests, 1);
    expect(gateway.permissionRequests, 0);

    expect(location.toJson(), {
      'latitude': -6.7475,
      'longitude': -79.8425,
      'accuracy': 12.5,
    });
  });

  test('accepts existing always permission', () async {
    gateway.permission = LocationPermission.always;

    await service.getCurrentLocation();

    expect(gateway.positionRequests, 1);
    expect(gateway.permissionRequests, 0);
  });

  test('requests missing location permission', () async {
    gateway.permission = LocationPermission.denied;

    await service.getCurrentLocation();

    expect(gateway.permissionRequests, 1);
    expect(gateway.positionRequests, 1);
  });

  test('rejects denied permission', () async {
    gateway.permission = LocationPermission.denied;
    gateway.requestedPermission = LocationPermission.denied;

    await expectLater(
      service.getCurrentLocation(),
      throwsA(locationError(CitizenLocationError.permissionDenied)),
    );

    expect(gateway.positionRequests, 0);
  });

  test('rejects permanently denied permission', () async {
    gateway.permission = LocationPermission.deniedForever;

    await expectLater(
      service.getCurrentLocation(),
      throwsA(locationError(CitizenLocationError.permissionDeniedForever)),
    );

    expect(gateway.permissionRequests, 0);
    expect(gateway.positionRequests, 0);
  });

  test('rejects disabled location service', () async {
    gateway.enabled = false;

    await expectLater(
      service.getCurrentLocation(),
      throwsA(locationError(CitizenLocationError.serviceDisabled)),
    );

    expect(gateway.positionRequests, 0);
  });

  test('handles GPS timeout', () async {
    gateway.failure = TimeoutException('GPS timeout');

    await expectLater(
      service.getCurrentLocation(),
      throwsA(locationError(CitizenLocationError.timeout)),
    );
  });

  test('rejects inaccurate location', () async {
    gateway.position = const CitizenLocation(
      latitude: -6.7475,
      longitude: -79.8425,
      accuracy: 75,
    );

    await expectLater(
      service.getCurrentLocation(),
      throwsA(locationError(CitizenLocationError.inaccurate)),
    );
  });

  test('rejects invalid coordinates', () async {
    gateway.position = const CitizenLocation(
      latitude: 100,
      longitude: -79.8425,
      accuracy: 12,
    );

    await expectLater(
      service.getCurrentLocation(),
      throwsA(locationError(CitizenLocationError.invalidLocation)),
    );
  });

  test('rejects nonpositive accuracy', () async {
    gateway.position = const CitizenLocation(
      latitude: -6.7475,
      longitude: -79.8425,
      accuracy: 0,
    );

    await expectLater(
      service.getCurrentLocation(),
      throwsA(locationError(CitizenLocationError.invalidLocation)),
    );
  });

  test('accepts exactly 50 meters of accuracy', () async {
    gateway.position = const CitizenLocation(
      latitude: -6.7475,
      longitude: -79.8425,
      accuracy: 50,
    );

    final location = await service.getCurrentLocation();

    expect(location.hasAcceptableAccuracy, isTrue);
  });

  test('handles unexpected location errors', () async {
    gateway.failure = StateError('Location unavailable');

    await expectLater(
      service.getCurrentLocation(),
      throwsA(locationError(CitizenLocationError.unavailable)),
    );
  });

  test('can open device and application settings', () async {
    expect(await service.openAppSettings(), isTrue);
    expect(await service.openLocationSettings(), isTrue);

    expect(gateway.appSettingsRequests, 1);
    expect(gateway.locationSettingsRequests, 1);
  });
}
