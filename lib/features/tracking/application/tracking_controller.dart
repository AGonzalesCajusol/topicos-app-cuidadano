import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';

import '../../auth/application/auth_controller.dart';

import '../../programming/data/models/programming_models.dart';
import '../../programming/data/repositories/programming_repository.dart';

import '../data/models/tracking_models.dart';

enum TrackingLoadStatus { initial, loading, loaded, error, accessLost }

class TrackingController extends ChangeNotifier {
  TrackingController(this._auth, this._repository, this.programmingId) {
    _sessionIdentity = _auth.sessionIdentity;
    _zoneId = _auth.citizen?.zoneId;

    if (_sessionIdentity == null || _zoneId == null) {
      _status = TrackingLoadStatus.accessLost;
    }

    _auth.addListener(_onAuthChanged);
  }

  final AuthController _auth;
  final ProgrammingRepository _repository;

  final int programmingId;

  late final Object? _sessionIdentity;
  late final int? _zoneId;

  TrackingLoadStatus _status = TrackingLoadStatus.initial;

  TrackingModel? _result;
  ApiException? _error;

  Timer? _timer;

  bool _visible = false;
  bool _disposed = false;
  bool _inFlight = false;
  bool _retryActive = false;

  int _generation = 0;

  TrackingLoadStatus get status => _status;
  TrackingModel? get result => _result;
  ApiException? get error => _error;

  bool get isBusy => _inFlight;
  bool get isVisible => _visible;

  bool get accessLost => _status == TrackingLoadStatus.accessLost;

  bool get isPolling =>
      _visible && !accessLost && (_result?.isActive == true || _retryActive);

  bool get canRequest =>
      !_disposed &&
      _visible &&
      !_inFlight &&
      !accessLost &&
      !_auth.isBusy &&
      _auth.isAuthenticated &&
      !_auth.needsZone &&
      _auth.sessionIdentity == _sessionIdentity &&
      _auth.citizen?.zoneId == _zoneId;

  Future<void> setVisible(bool visible) async {
    if (_disposed || _visible == visible) return;

    _visible = visible;

    _timer?.cancel();
    _timer = null;

    if (visible && !accessLost) {
      await refresh();
    }

    _notify();
  }

  Future<void> refresh() async {
    if (_disposed || !_visible || accessLost || _inFlight) {
      return;
    }

    _timer?.cancel();
    _timer = null;

    if (_auth.isBusy) {
      _schedule(const Duration(seconds: 15));
      return;
    }

    if (!canRequest) return;

    final generation = ++_generation;

    _inFlight = true;
    _error = null;

    if (_result == null) {
      _status = TrackingLoadStatus.loading;
    }

    _notify();

    Duration? nextDelay;

    try {
      final response = await _auth.runAuthenticated(
        (token) =>
            _repository.tracking(token: token, programmingId: programmingId),
      );

      if (_disposed || generation != _generation) {
        return;
      }

      if (response.programmingId != programmingId ||
          response.zoneId != _zoneId) {
        invalidProgrammingResponse();
      }

      _result = response;

      _status = TrackingLoadStatus.loaded;

      _retryActive = response.isActive;

      if (response.isActive) {
        nextDelay = Duration(seconds: response.pollIntervalSeconds);
      }
    } on ApiException catch (error) {
      if (_disposed || generation != _generation) {
        return;
      }

      _result = null;
      _error = error;
      _status = TrackingLoadStatus.error;

      final stop = [
        ApiErrorType.notFound,
        ApiErrorType.unauthorized,
        ApiErrorType.forbidden,
        ApiErrorType.conflict,
        ApiErrorType.invalidResponse,
      ].contains(error.type);

      if (stop) {
        _retryActive = false;
      } else if (_retryActive) {
        nextDelay = Duration(
          seconds: error.type == ApiErrorType.rateLimited ? 60 : 15,
        );
      }
    } catch (_) {
      if (_disposed || generation != _generation) {
        return;
      }

      _result = null;

      _error = const ApiException(
        type: ApiErrorType.unknown,
        message: 'No pudimos actualizar el seguimiento.',
      );

      _status = TrackingLoadStatus.error;

      if (_retryActive) {
        nextDelay = const Duration(seconds: 15);
      }
    } finally {
      _inFlight = false;

      if (!_disposed && generation == _generation && nextDelay != null) {
        _schedule(nextDelay);
      }

      _notify();
    }
  }

  void _schedule(Duration delay) {
    _timer?.cancel();

    if (_disposed || !_visible || accessLost) {
      return;
    }

    _timer = Timer(delay, () {
      _timer = null;

      unawaited(refresh());
    });
  }

  void _onAuthChanged() {
    if (_disposed) return;

    if (_auth.sessionIdentity != _sessionIdentity ||
        _auth.citizen?.zoneId != _zoneId ||
        !_auth.isAuthenticated) {
      _generation++;

      _timer?.cancel();
      _timer = null;

      _result = null;
      _error = null;
      _retryActive = false;

      _status = TrackingLoadStatus.accessLost;
    }

    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;

    _generation++;

    _timer?.cancel();
    _auth.removeListener(_onAuthChanged);

    super.dispose();
  }
}
