import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/location/citizen_location_service.dart';
import '../models/citizen_zone_model.dart';
import '../repositories/citizen_zone_repository.dart';

enum CitizenZoneStatus { idle, loading, ready, noZone, detecting, confirmationRequired, confirming, error }

class CitizenZoneProvider extends ChangeNotifier {
  CitizenZoneProvider({required this.repository, required this.locationService});

  final CitizenZoneRepository repository;
  final CitizenLocationService locationService;
  CitizenZoneStatus status = CitizenZoneStatus.idle;
  CitizenZoneSnapshot? currentZone;
  CitizenZoneSnapshot? detectedZone;
  CitizenLocation? detectedLocation;
  String? errorMessage;
  bool _busy = false;

  Future<void> loadCurrentZone() async {
    if (_busy) return;
    _busy = true;
    status = CitizenZoneStatus.loading;
    errorMessage = null;
    notifyListeners();
    try {
      currentZone = await repository.getCurrentZone();
      status = currentZone == null ? CitizenZoneStatus.noZone : CitizenZoneStatus.ready;
    } on ApiException catch (error) {
      errorMessage = error.message;
      status = CitizenZoneStatus.error;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> detectZone() async {
    if (_busy) return;
    _busy = true;
    status = CitizenZoneStatus.detecting;
    errorMessage = null;
    notifyListeners();
    try {
      final location = await locationService.getCurrentLocation();
      final detected = await repository.detectZone(location);
      detectedLocation = location;
      detectedZone = detected;
      status = detected == null ? CitizenZoneStatus.noZone : CitizenZoneStatus.confirmationRequired;
    } on LocationException catch (error) {
      errorMessage = error.message;
      status = CitizenZoneStatus.error;
    } on ApiException catch (error) {
      errorMessage = error.message;
      status = CitizenZoneStatus.error;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> confirmDetectedZone() async {
    final location = detectedLocation;
    if (_busy || location == null || detectedZone == null) return;
    _busy = true;
    status = CitizenZoneStatus.confirming;
    errorMessage = null;
    notifyListeners();
    try {
      currentZone = await repository.confirmZone(location);
      detectedZone = null;
      detectedLocation = null;
      status = CitizenZoneStatus.ready;
    } on ApiException catch (error) {
      errorMessage = error.message;
      status = CitizenZoneStatus.error;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void cancelDetection() {
    if (_busy) return;
    detectedZone = null;
    detectedLocation = null;
    errorMessage = null;
    status = currentZone == null ? CitizenZoneStatus.noZone : CitizenZoneStatus.ready;
    notifyListeners();
  }
}
