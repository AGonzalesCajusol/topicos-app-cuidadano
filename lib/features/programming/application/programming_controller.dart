import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';

import '../../auth/application/auth_controller.dart';

import '../data/models/programming_models.dart';
import '../data/repositories/programming_repository.dart';

enum ProgrammingLoadStatus { initial, loading, loaded, error }

class ProgrammingController extends ChangeNotifier {
  ProgrammingController(this._auth, this._repository) {
    _sessionIdentity = _auth.sessionIdentity;
    _zoneId = _auth.citizen?.zoneId;

    _auth.addListener(_onAuthChanged);
  }

  final AuthController _auth;
  final ProgrammingRepository _repository;

  ProgrammingLoadStatus _status = ProgrammingLoadStatus.initial;

  ProgrammingCollection? _result;
  ApiException? _error;

  DateTime? _month;
  DateTime? _selectedDate;

  ProgrammingStatus? _filter;

  Object? _sessionIdentity;
  int? _zoneId;

  bool _daily = false;
  bool _disposed = false;

  int _generation = 0;

  ProgrammingLoadStatus get status => _status;

  ProgrammingCollection? get result => _result;

  ApiException? get error => _error;

  DateTime? get month => _month;
  DateTime? get selectedDate => _selectedDate;

  ProgrammingStatus? get filter => _filter;

  bool get isBusy => _status == ProgrammingLoadStatus.loading;

  bool get isEmpty => _status == ProgrammingLoadStatus.loaded && items.isEmpty;

  bool get canRequest =>
      !_disposed &&
      !isBusy &&
      !_auth.isBusy &&
      _auth.isAuthenticated &&
      !_auth.needsZone;

  List<ProgrammingModel> get items => _result?.items ?? const [];

  List<ProgrammingModel> get selectedItems {
    final date = _selectedDate;

    if (date == null) return items;

    return _result?.forDate(date) ?? const [];
  }

  Set<String> get markedDates {
    return items.map((item) => calendarDate(item.date)).toSet();
  }

  Future<void> loadToday() async {
    if (!canRequest) return;

    _daily = true;
    _filter = null;

    await _load((token) => _repository.today(token: token));
  }

  Future<void> loadMonth(DateTime? date, {ProgrammingStatus? filter}) async {
    if (!canRequest) return;

    _daily = false;

    _month = date == null ? null : DateTime.utc(date.year, date.month);

    _filter = filter;

    await _load(
      (token) => _repository.month(token: token, month: _month, status: filter),
    );
  }

  Future<void> previousMonth() async {
    final current = _month;

    if (current == null) return;

    await loadMonth(
      DateTime.utc(current.year, current.month - 1),
      filter: _filter,
    );
  }

  Future<void> nextMonth() async {
    final current = _month;

    if (current == null) return;

    await loadMonth(
      DateTime.utc(current.year, current.month + 1),
      filter: _filter,
    );
  }

  Future<void> applyFilter(ProgrammingStatus? filter) async {
    final current = _month;

    if (current == null || _daily) return;

    await loadMonth(current, filter: filter);
  }

  void selectDate(DateTime date) {
    if (_disposed || isBusy || _result == null) {
      return;
    }

    final selected = DateTime.utc(date.year, date.month, date.day);

    if (selected.isBefore(_result!.from) || selected.isAfter(_result!.to)) {
      return;
    }

    _selectedDate = selected;

    notifyListeners();
  }

  Future<void> refresh() async {
    if (_daily) {
      await loadToday();
      return;
    }

    final current = _month;

    if (current != null) {
      await loadMonth(current, filter: _filter);
    } else {
      await loadMonth(null, filter: _filter);
    }
  }

  Future<void> _load(
    Future<ProgrammingCollection> Function(String token) operation,
  ) async {
    if (!canRequest) return;

    final generation = ++_generation;

    _status = ProgrammingLoadStatus.loading;
    _error = null;
    _result = null;

    _notify();

    try {
      final result = await _auth.runAuthenticated(
        operation,
        zoneIdFromResult: (result) => result.zoneId,
      );

      if (_disposed || generation != _generation) {
        return;
      }

      _result = result;

      _month = DateTime.utc(result.from.year, result.from.month);

      final selected = _selectedDate;

      if (_daily) {
        _selectedDate = result.today;
      } else if (selected != null &&
          !selected.isBefore(result.from) &&
          !selected.isAfter(result.to)) {
        _selectedDate = selected;
      } else if (!result.today.isBefore(result.from) &&
          !result.today.isAfter(result.to)) {
        _selectedDate = result.today;
      } else {
        _selectedDate = result.from;
      }

      _status = ProgrammingLoadStatus.loaded;
    } on ApiException catch (error) {
      if (_disposed || generation != _generation) return;

      _error = error;
      _status = ProgrammingLoadStatus.error;
    } catch (_) {
      if (_disposed || generation != _generation) return;

      _error = const ApiException(
        type: ApiErrorType.unknown,
        message: 'No pudimos consultar las programaciones.',
      );

      _status = ProgrammingLoadStatus.error;
    } finally {
      _notify();
    }
  }

  void _onAuthChanged() {
    final session = _auth.sessionIdentity;
    final zoneId = _auth.citizen?.zoneId;

    if (session == _sessionIdentity && zoneId == _zoneId) {
      _notify();
      return;
    }

    _sessionIdentity = session;
    _zoneId = zoneId;

    _generation++;

    _result = null;
    _error = null;
    _selectedDate = null;

    _status = ProgrammingLoadStatus.initial;

    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;

    _auth.removeListener(_onAuthChanged);

    super.dispose();
  }
}
