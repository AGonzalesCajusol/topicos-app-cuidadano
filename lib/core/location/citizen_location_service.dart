import 'dart:async';

import 'package:geolocator/geolocator.dart';

class CitizenLocation {
  const CitizenLocation({required this.latitude, required this.longitude, required this.accuracy});

  final double latitude;
  final double longitude;
  final double accuracy;

  Map<String, dynamic> toJson() => {'latitude': latitude, 'longitude': longitude, 'accuracy': accuracy};
}

abstract interface class LocationReader {
  Future<bool> isServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<Position> getCurrentPosition();
}

class GeolocatorReader implements LocationReader {
  const GeolocatorReader();

  @override
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() => Geolocator.requestPermission();

  @override
  Future<Position> getCurrentPosition() => Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 0,
        ),
      );
}

class LocationException implements Exception {
  const LocationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class LocationServiceDisabledException extends LocationException {
  const LocationServiceDisabledException() : super('Activa el GPS para detectar tu zona.');
}

class LocationPermissionDeniedException extends LocationException {
  const LocationPermissionDeniedException() : super('Se necesita permiso de ubicación para detectar tu zona.');
}

class LocationPermissionPermanentlyDeniedException extends LocationException {
  const LocationPermissionPermanentlyDeniedException() : super('El permiso de ubicación está bloqueado. Actívalo desde Ajustes.');
}

class LocationAccuracyException extends LocationException {
  const LocationAccuracyException(this.actual, this.maximum) : super('La precisión GPS no es suficiente. Acércate a un lugar con mejor señal.');

  final double actual;
  final double maximum;
}

class LocationTimeoutException extends LocationException {
  const LocationTimeoutException() : super('No se pudo obtener la ubicación a tiempo.');
}

class CitizenLocationService {
  CitizenLocationService({LocationReader? reader, this.maximumAccuracyMeters = 100, this.timeout = const Duration(seconds: 20)}) : _reader = reader ?? const GeolocatorReader();

  final LocationReader _reader;
  final double maximumAccuracyMeters;
  final Duration timeout;

  Future<CitizenLocation> getCurrentLocation() async {
    if (!await _reader.isServiceEnabled()) throw const LocationServiceDisabledException();

    var permission = await _reader.checkPermission();
    if (permission == LocationPermission.denied) permission = await _reader.requestPermission();
    if (permission == LocationPermission.denied) throw const LocationPermissionDeniedException();
    if (permission == LocationPermission.deniedForever) throw const LocationPermissionPermanentlyDeniedException();

    try {
      final position = await _reader.getCurrentPosition().timeout(timeout);
      final accuracy = position.accuracy;
      if (!accuracy.isFinite || accuracy < 0 || accuracy > maximumAccuracyMeters) {
        throw LocationAccuracyException(accuracy, maximumAccuracyMeters);
      }
      return CitizenLocation(latitude: position.latitude, longitude: position.longitude, accuracy: accuracy);
    } on TimeoutException {
      throw const LocationTimeoutException();
    }
  }
}
