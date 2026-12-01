import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';

import '../../auth/application/auth_controller.dart';

import '../data/models/programming_detail_model.dart';
import '../data/models/programming_models.dart';
import '../data/repositories/programming_repository.dart';

enum ProgrammingDetailStatus { initial, loading, loaded, error, accessLost }

class ProgrammingDetailController extends ChangeNotifier {
  ProgrammingDetailController(
    this._auth,
    this._repository,
    this.programmingId,
  ) {
    _sessionIdentity = _auth.sessionIdentity;
    _zoneId = _auth.citizen?.zoneId;

    if (_sessionIdentity == null || _zoneId == null) {
      _status = ProgrammingDetailStatus.accessLost;
    }

    _auth.addListener(_onAuthChanged);
  }

  final AuthController _auth;
  final ProgrammingRepository _repository;

  final int programmingId;

  late final Object? _sessionIdentity;
  late final int? _zoneId;

  ProgrammingDetailStatus _status = ProgrammingDetailStatus.initial;

  ProgrammingDetailModel? _detail;

  ApiException? _error;

  bool _disposed = false;

  int _generation = 0;

  ProgrammingDetailStatus get status => _status;

  ProgrammingDetailModel? get detail => _detail;

  ApiException? get error => _error;

  bool get isBusy => _status == ProgrammingDetailStatus.loading;

  bool get accessLost => _status == ProgrammingDetailStatus.accessLost;

  bool get canRequest =>
      !_disposed &&
      !isBusy &&
      !accessLost &&
      !_auth.isBusy &&
      _auth.isAuthenticated &&
      !_auth.needsZone &&
      _auth.sessionIdentity == _sessionIdentity &&
      _auth.citizen?.zoneId == _zoneId;

  Future<void> load() async {
    if (!canRequest) return;

    final generation = ++_generation;

    _detail = null;
    _error = null;

    _status = ProgrammingDetailStatus.loading;

    _notify();

    try {
      final result = await _auth.runAuthenticated(
        (token) =>
            _repository.detail(token: token, programmingId: programmingId),
      );

      if (_disposed || generation != _generation) {
        return;
      }

      if (result.id != programmingId || result.zoneId != _zoneId) {
        invalidProgrammingResponse();
      }

      _detail = result;

      _status = ProgrammingDetailStatus.loaded;
    } on ApiException catch (error) {
      if (_disposed || generation != _generation) {
        return;
      }

      _error = error;
      _status = ProgrammingDetailStatus.error;
    } catch (_) {
      if (_disposed || generation != _generation) {
        return;
      }

      _error = const ApiException(
        type: ApiErrorType.unknown,
        message: 'No pudimos consultar el detalle del servicio.',
      );

      _status = ProgrammingDetailStatus.error;
    } finally {
      _notify();
    }
  }

  Future<void> refresh() => load();

  void _onAuthChanged() {
    if (_disposed) return;

    if (_auth.sessionIdentity != _sessionIdentity ||
        _auth.citizen?.zoneId != _zoneId ||
        !_auth.isAuthenticated) {
      _generation++;

      _detail = null;
      _error = null;

      _status = ProgrammingDetailStatus.accessLost;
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

    _auth.removeListener(_onAuthChanged);

    super.dispose();
  }
}
