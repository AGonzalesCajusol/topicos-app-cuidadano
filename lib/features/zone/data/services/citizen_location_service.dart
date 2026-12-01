import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../models/citizen_location.dart';

enum CitizenLocationError {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  inaccurate,
  invalidLocation,
  unavailable,
}

class CitizenLocationException implements Exception {
  const CitizenLocationException(this.type, this.message);

  final CitizenLocationError type;
  final String message;
}

abstract interface class LocationGateway {
  Future<bool> isServiceEnabled();

  Future<LocationPermission> checkPermission();

  Future<LocationPermission> requestPermission();

  Future<CitizenLocation> currentPosition();

  Future<bool> openLocationSettings();

  Future<bool> openAppSettings();
}

class GeolocatorLocationGateway implements LocationGateway {
  @override
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  @override
  Future<CitizenLocation> currentPosition() async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 30),
      ),
    );

    return CitizenLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
    );
  }

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}

class CitizenLocationService {
  CitizenLocationService({LocationGateway? gateway})
    : _gateway = gateway ?? GeolocatorLocationGateway();

  final LocationGateway _gateway;

  Future<CitizenLocation> getCurrentLocation() async {
    try {
      if (!await _gateway.isServiceEnabled()) {
        throw const CitizenLocationException(
          CitizenLocationError.serviceDisabled,
          'Activa la ubicación de tu dispositivo para continuar.',
        );
      }

      var permission = await _gateway.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await _gateway.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        throw const CitizenLocationException(
          CitizenLocationError.permissionDeniedForever,
          'Habilita el permiso de ubicación desde los ajustes.',
        );
      }

      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        throw const CitizenLocationException(
          CitizenLocationError.permissionDenied,
          'Necesitamos tu permiso de ubicación para detectar tu zona.',
        );
      }

      final location = await _gateway.currentPosition();

      if (!location.hasValidCoordinates || !location.hasValidAccuracy) {
        throw const CitizenLocationException(
          CitizenLocationError.invalidLocation,
          'No pudimos obtener una ubicación válida.',
        );
      }

      if (!location.hasAcceptableAccuracy) {
        throw const CitizenLocationException(
          CitizenLocationError.inaccurate,
          'La ubicación tiene poca precisión. '
          'Intenta nuevamente en un espacio abierto.',
        );
      }

      return location;
    } on CitizenLocationException {
      rethrow;
    } on TimeoutException {
      throw const CitizenLocationException(
        CitizenLocationError.timeout,
        'No pudimos obtener tu ubicación a tiempo. '
        'Intenta nuevamente.',
      );
    } catch (_) {
      throw const CitizenLocationException(
        CitizenLocationError.unavailable,
        'No pudimos obtener tu ubicación. Intenta nuevamente.',
      );
    }
  }

  Future<bool> openLocationSettings() => _gateway.openLocationSettings();

  Future<bool> openAppSettings() => _gateway.openAppSettings();
}
