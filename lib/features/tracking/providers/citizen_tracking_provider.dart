import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/auth/citizen_session_manager.dart';
import '../models/citizen_tracking_model.dart';
import '../repositories/citizen_tracking_repository.dart';

abstract interface class TrackingTimer {
  void cancel();
}

abstract interface class TrackingClock {
  TrackingTimer periodic(Duration interval, void Function() callback);
}

class SystemTrackingClock implements TrackingClock {
  const SystemTrackingClock();

  @override
  TrackingTimer periodic(Duration interval, void Function() callback) => _SystemTrackingTimer(Timer.periodic(interval, (_) => callback()));
}

class _SystemTrackingTimer implements TrackingTimer {
  const _SystemTrackingTimer(this._timer);

  final Timer _timer;

  @override
  void cancel() => _timer.cancel();
}

enum CitizenTrackingStatus { idle, loading, active, noLocation, stale, lowAccuracy, unavailable, error }

class CitizenTrackingProvider extends ChangeNotifier {
  CitizenTrackingProvider({required this.repository, this.clock = const SystemTrackingClock(), this.interval = const Duration(seconds: 15), this.sessionManager}) {
    sessionManager?.addListener(_onSessionChanged);
  }

  final CitizenTrackingRepository repository;
  final TrackingClock clock;
  final Duration interval;
  final CitizenSessionManager? sessionManager;
  CitizenTrackingStatus status = CitizenTrackingStatus.idle;
  CitizenTrackingModel? tracking;
  String? errorMessage;
  TrackingTimer? _timer;
  bool _started = false;
  bool _requestInFlight = false;
  int _generation = 0;
  bool _disposed = false;

  bool get isPolling => _started;
  bool get isStale => tracking?.isStale == true;
  bool get hasLowAccuracy => tracking?.isLowAccuracy == true;

  void start(int programmingId) {
    if (_started) return;
    _started = true;
    unawaited(refresh(programmingId));
    _timer = clock.periodic(interval, () => unawaited(refresh(programmingId)));
  }

  Future<void> refresh(int programmingId) async {
    if (_requestInFlight) return;
    _requestInFlight = true;
    final generation = _generation;
    if (tracking == null) {
      status = CitizenTrackingStatus.loading;
      if (!_disposed) notifyListeners();
    }
    try {
      final result = await repository.getLatest(programmingId);
      if (generation != _generation) return;
      tracking = result;
      errorMessage = null;
      status = _statusFor(result);
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 404 || error.statusCode == 409) {
        stop();
        tracking = null;
        status = CitizenTrackingStatus.unavailable;
      } else {
        status = CitizenTrackingStatus.error;
      }
      errorMessage = error.message;
    } finally {
      _requestInFlight = false;
      if (!_disposed) notifyListeners();
    }
  }

  void stop() {
    _started = false;
    _generation++;
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    sessionManager?.removeListener(_onSessionChanged);
    stop();
    super.dispose();
  }

  void _onSessionChanged() {
    if (sessionManager?.sessionExpired == true) stop();
  }

  CitizenTrackingStatus _statusFor(CitizenTrackingModel value) {
    if (value.location == null) return CitizenTrackingStatus.noLocation;
    if (value.isStale == true) return CitizenTrackingStatus.stale;
    if (value.isLowAccuracy == true) return CitizenTrackingStatus.lowAccuracy;
    return CitizenTrackingStatus.active;
  }
}
