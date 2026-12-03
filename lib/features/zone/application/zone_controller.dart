import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../auth/application/auth_controller.dart';
import '../data/models/zone_models.dart';
import '../data/repositories/zone_repository.dart';
import '../data/services/citizen_location_service.dart';

enum ZoneOperation { idle, loading, detecting, confirming }

class ZoneController extends ChangeNotifier {
  ZoneController({
    required this._auth,
    required this._repository,
    required this._locationService,
  });

  final AuthController _auth;
  final ZoneRepository _repository;
  final CitizenLocationService _locationService;

  ZoneOperation _operation = ZoneOperation.idle;

  CurrentZoneModel? _current;
  ZoneDetectionModel? _detection;
  ZoneConfirmationModel? _confirmation;

  List<ZoneModel> _availableZones = const [];
  ZoneModel? _selectedZone;
  bool _zonesLoaded = false;

  ApiException? _apiError;
  CitizenLocationException? _locationError;

  bool _disposed = false;

  ZoneOperation get operation => _operation;

  CurrentZoneModel? get current => _current;
  ZoneDetectionModel? get detection => _detection;
  ZoneConfirmationModel? get confirmation => _confirmation;

  List<ZoneModel> get availableZones => _availableZones;
  ZoneModel? get selectedZone => _selectedZone;
  bool get hasLoadedAvailableZones => _zonesLoaded;

  ApiException? get apiError => _apiError;
  CitizenLocationException? get locationError => _locationError;

  bool get isBusy => _operation != ZoneOperation.idle;

  bool get canDetect => !isBusy && _current != null;

  bool get canConfirm =>
      !isBusy &&
      _current != null &&
      _detection?.canConfirm == true &&
      _detection?.zone != null;

  bool get canAssignManually =>
      !isBusy && _current != null && _selectedZone != null;

  String? get errorMessage => _locationError?.message ?? _apiError?.message;

  Future<void> load() async {
    await _run(ZoneOperation.loading, (session) async {
      _current = null;
      _detection = null;
      _confirmation = null;

      final result = await _auth.runAuthenticated<CurrentZoneModel>(
        (token) => _repository.currentZone(token: token),
        zoneIdFromResult: (result) => result.zone?.id,
      );

      if (!_sameSession(session)) return;

      _current = result;
    });
  }

  Future<void> loadAvailableZones({bool force = false}) async {
    if (_zonesLoaded && !force) return;

    await _run(ZoneOperation.loading, (session) async {
      final result = await _auth.runAuthenticated<List<ZoneModel>>(
        (token) => _repository.availableZones(token: token),
      );

      if (!_sameSession(session)) return;

      _availableZones = result;
      _zonesLoaded = true;

      if (_selectedZone != null &&
          !_availableZones.any((zone) => zone.id == _selectedZone!.id)) {
        _selectedZone = null;
      }
    });
  }

  void selectZone(int? zoneId) {
    if (isBusy || _disposed) return;

    ZoneModel? selected;

    if (zoneId != null) {
      for (final zone in _availableZones) {
        if (zone.id == zoneId) {
          selected = zone;
          break;
        }
      }
    }

    _selectedZone = selected;
    _apiError = null;
    _locationError = null;

    notifyListeners();
  }

  Future<void> detect() async {
    if (!canDetect) return;

    await _run(ZoneOperation.detecting, (session) async {
      _detection = null;
      _confirmation = null;

      final location = await _locationService.getCurrentLocation();

      if (!_sameSession(session)) return;

      final result = await _auth.runAuthenticated<ZoneDetectionModel>(
        (token) => _repository.detectZone(token: token, location: location),
      );

      if (!_sameSession(session)) return;

      _detection = result;
    });
  }

  Future<void> confirm() async {
    if (!canConfirm) return;

    final detection = _detection!;
    final expectedZoneId = _current!.zone?.id;

    await _run(ZoneOperation.confirming, (session) async {
      _confirmation = null;

      try {
        final result = await _auth.runAuthenticated<ZoneConfirmationModel>(
          (token) => _repository.confirmZone(
            token: token,
            zoneId: detection.zone!.id,
            expectedZoneId: expectedZoneId,
            location: detection.location,
          ),
          zoneIdFromResult: (result) => result.zone.id,
        );

        if (!_sameSession(session)) return;

        _confirmation = result;
        _current = CurrentZoneModel.fromConfirmation(result);
        _detection = null;
      } catch (_) {
        if (_sameSession(session)) {
          _current = null;
          _detection = null;
        }

        rethrow;
      }
    });
  }

  Future<void> assignManually() async {
    if (!canAssignManually) return;

    final selected = _selectedZone!;
    final expectedZoneId = _current!.zone?.id;

    await _run(ZoneOperation.confirming, (session) async {
      _confirmation = null;

      try {
        final result = await _auth.runAuthenticated<ZoneConfirmationModel>(
          (token) => _repository.assignZoneManually(
            token: token,
            zoneId: selected.id,
            expectedZoneId: expectedZoneId,
          ),
          zoneIdFromResult: (result) => result.zone.id,
        );

        if (!_sameSession(session)) return;

        _confirmation = result;
        _current = CurrentZoneModel.fromConfirmation(result);
        _detection = null;
        _selectedZone = null;
      } catch (_) {
        if (_sameSession(session)) {
          _current = null;
          _detection = null;
        }

        rethrow;
      }
    });
  }

  void discardDetection() {
    if (isBusy || _disposed) return;

    _detection = null;
    _confirmation = null;
    _apiError = null;
    _locationError = null;

    notifyListeners();
  }

  Future<bool> openLocationSettings() =>
      _locationService.openLocationSettings();

  Future<bool> openAppSettings() => _locationService.openAppSettings();

  bool _sameSession(Object session) =>
      !_disposed && _auth.sessionIdentity == session;

  Future<void> _run(
    ZoneOperation operation,
    Future<void> Function(Object session) action,
  ) async {
    final session = _auth.sessionIdentity;

    if (_disposed || isBusy || session == null) return;

    _operation = operation;
    _apiError = null;
    _locationError = null;

    notifyListeners();

    try {
      await action(session);
    } on CitizenLocationException catch (error) {
      if (_sameSession(session)) {
        _locationError = error;
      }
    } on ApiException catch (error) {
      if (_sameSession(session)) {
        _apiError = error;
      }
    } catch (_) {
      if (_sameSession(session)) {
        _apiError = const ApiException(
          type: ApiErrorType.unknown,
          message: 'No se pudo completar la operación.',
        );
      }
    } finally {
      _operation = ZoneOperation.idle;

      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
