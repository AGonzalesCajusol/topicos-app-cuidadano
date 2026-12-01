import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';

import '../../auth/application/auth_controller.dart';

import '../../programming/data/models/programming_models.dart';
import '../../programming/data/repositories/programming_repository.dart';

import '../data/models/rating_models.dart';

class RatingController extends ChangeNotifier {
  RatingController(this._auth, this._repository, this.programmingId) {
    _session = _auth.sessionIdentity;
    _zoneId = _auth.citizen?.zoneId;

    _accessLost = _session == null || _zoneId == null;

    _auth.addListener(_onAuthChanged);
  }

  final AuthController _auth;
  final ProgrammingRepository _repository;
  final int programmingId;

  late final Object? _session;
  late final int? _zoneId;

  RatingModel? _result;
  ApiException? _error;

  bool _disposed = false;
  bool _busy = false;
  bool _accessLost = false;
  bool _attempted = false;

  int _generation = 0;

  RatingModel? get result => _result;
  ApiException? get error => _error;

  bool get isBusy => _busy;
  bool get accessLost => _accessLost;
  bool get attempted => _attempted;

  bool get canRequest =>
      !_disposed &&
      !_busy &&
      !_accessLost &&
      !_auth.isBusy &&
      _auth.isAuthenticated &&
      !_auth.needsZone &&
      _auth.sessionIdentity == _session &&
      _auth.citizen?.zoneId == _zoneId;

  bool get canSubmit => canRequest && _result?.canRate == true;

  Future<void> load() async {
    if (!canRequest) return;

    await _execute(
      (token) =>
          _repository.getRating(token: token, programmingId: programmingId),
    );
  }

  Future<void> submit({required int stars, String? comment}) async {
    if (!canSubmit ||
        stars < 1 ||
        stars > 5 ||
        (comment != null && comment.runes.length > 500)) {
      return;
    }

    await _execute(
      (token) => _repository.submitRating(
        token: token,
        programmingId: programmingId,
        stars: stars,
        comment: comment,
      ),
    );
  }

  Future<void> _execute(
    Future<RatingModel> Function(String token) operation,
  ) async {
    if (!canRequest) return;

    final generation = ++_generation;

    _busy = true;
    _attempted = true;
    _error = null;

    _notify();

    try {
      final result = await _auth.runAuthenticated(operation);

      if (_disposed || generation != _generation) return;

      if (result.programmingId != programmingId || result.zoneId != _zoneId) {
        invalidProgrammingResponse();
      }

      _result = result;
    } on ApiException catch (error) {
      if (_disposed || generation != _generation) return;

      // Antes de intentar otro envio, consultar nuevamente.
      // El servidor pudo guardar la calificacion aunque se
      // haya perdido la respuesta HTTP.
      _result = null;
      _error = error;
    } catch (_) {
      if (_disposed || generation != _generation) return;

      _result = null;

      _error = const ApiException(
        type: ApiErrorType.unknown,
        message: 'No pudimos completar la operación.',
      );
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _onAuthChanged() {
    if (_disposed) return;

    if (_auth.sessionIdentity != _session ||
        _auth.citizen?.zoneId != _zoneId ||
        !_auth.isAuthenticated) {
      _generation++;

      _result = null;
      _error = null;
      _accessLost = true;
    }

    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;

    _auth.removeListener(_onAuthChanged);

    super.dispose();
  }
}
