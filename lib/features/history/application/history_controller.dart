import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';

import '../../auth/application/auth_controller.dart';
import '../../programming/data/models/programming_models.dart';
import '../../programming/data/repositories/programming_repository.dart';
import '../../tracking/data/models/tracking_models.dart';

import '../data/models/history_models.dart';

class HistoryController extends ChangeNotifier {
  HistoryController(this._auth, this._repository, this.programmingId) {
    _session = _auth.sessionIdentity;
    _zoneId = _auth.citizen?.zoneId;

    _accessLost = _session == null || _zoneId == null;

    _auth.addListener(_onAuthChanged);
  }

  final AuthController _auth;
  final ProgrammingRepository _repository;

  final int? programmingId;

  late final Object? _session;
  late final int? _zoneId;

  HistoryListModel? _list;
  HistoryDetailModel? _detail;
  List<TrackingPoint> _route = [];

  ApiException? _error;

  bool _busy = false;
  bool _disposed = false;
  bool _attempted = false;
  bool _accessLost = false;

  int _generation = 0;

  String? _from;
  String? _to;

  HistoryListModel? get list => _list;
  HistoryDetailModel? get detail => _detail;
  List<TrackingPoint> get route => List.unmodifiable(_route);

  ApiException? get error => _error;

  bool get isBusy => _busy;
  bool get attempted => _attempted;
  bool get accessLost => _accessLost;

  String? get from => _from;
  String? get to => _to;

  bool get canRequest =>
      !_disposed &&
      !_busy &&
      !_accessLost &&
      !_auth.isBusy &&
      _auth.isAuthenticated &&
      !_auth.needsZone &&
      _auth.sessionIdentity == _session &&
      _auth.citizen?.zoneId == _zoneId;

  Future<void> loadList({String? from, String? to, int page = 1}) async {
    if (!canRequest || programmingId != null) return;

    _from = from;
    _to = to;

    await _execute<HistoryListModel>(
      (token) =>
          _repository.history(token: token, from: from, to: to, page: page),
      (result) {
        if (result.zoneId != _zoneId) {
          invalidProgrammingResponse();
        }

        _list = result;
      },
    );
  }

  Future<void> refreshList() => loadList(from: _from, to: _to);

  Future<void> nextPage() async {
    final page = _list?.pagination;

    if (page == null || !page.hasMorePages) return;

    await loadList(from: _from, to: _to, page: page.currentPage + 1);
  }

  Future<void> previousPage() async {
    final page = _list?.pagination;

    if (page == null || page.currentPage <= 1) return;

    await loadList(from: _from, to: _to, page: page.currentPage - 1);
  }

  Future<void> loadDetail({bool append = false}) async {
    final id = programmingId;

    if (!canRequest || id == null) return;

    final previous = _detail;

    if (append && (previous == null || !previous.pagination.hasMorePages)) {
      return;
    }

    final page = append ? previous!.pagination.currentPage + 1 : 1;

    await _execute<HistoryDetailModel>(
      (token) => _repository.historyDetail(
        token: token,
        programmingId: id,
        routePage: page,
      ),
      (result) {
        if (result.programmingId != id || result.zoneId != _zoneId) {
          invalidProgrammingResponse();
        }

        if (append) {
          if (result.pagination.total != previous!.pagination.total ||
              result.route.isEmpty ||
              (_route.isNotEmpty && result.route.first.id <= _route.last.id)) {
            invalidProgrammingResponse();
          }
        }

        _route = [if (append) ..._route, ...result.route];

        _detail = result;
      },
    );
  }

  Future<void> _execute<T>(
    Future<T> Function(String token) operation,
    void Function(T result) apply,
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

      apply(result);
    } on ApiException catch (error) {
      if (_disposed || generation != _generation) return;

      _clearData();
      _error = error;
    } catch (_) {
      if (_disposed || generation != _generation) return;

      _clearData();

      _error = const ApiException(
        type: ApiErrorType.unknown,
        message: 'No pudimos consultar el historial.',
      );
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _clearData() {
    _list = null;
    _detail = null;
    _route = [];
  }

  void _onAuthChanged() {
    if (_disposed) return;

    if (_auth.sessionIdentity != _session ||
        _auth.citizen?.zoneId != _zoneId ||
        !_auth.isAuthenticated) {
      _generation++;
      _clearData();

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
