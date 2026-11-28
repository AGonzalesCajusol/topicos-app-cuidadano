import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../models/citizen_history_model.dart';
import '../repositories/citizen_history_repository.dart';

enum CitizenHistoryStatus { idle, loading, refreshing, ready, empty, loadingMore, error }

class CitizenHistoryProvider extends ChangeNotifier {
  CitizenHistoryProvider({required this.repository, this.filters = const CitizenHistoryFilters()});

  final CitizenHistoryRepository repository;
  CitizenHistoryFilters filters;
  CitizenHistoryStatus status = CitizenHistoryStatus.idle;
  final List<CitizenHistoryModel> items = [];
  Map<String, dynamic> meta = const {};
  Map<String, dynamic> links = const {};
  String? errorMessage;
  bool _requestInFlight = false;

  bool get hasNextPage => (meta['current_page'] as num?)?.toInt() != null && (meta['current_page'] as num).toInt() < ((meta['last_page'] as num?)?.toInt() ?? 1);

  Future<void> load({bool refresh = false}) async {
    if (_requestInFlight) return;
    _requestInFlight = true;
    status = items.isEmpty && !refresh ? CitizenHistoryStatus.loading : CitizenHistoryStatus.refreshing;
    errorMessage = null;
    if (refresh) items.clear();
    notifyListeners();
    try {
      final page = await repository.getList(filters: filters, page: 1);
      items..clear()..addAll(page.items);
      meta = page.meta;
      links = page.links;
      status = items.isEmpty ? CitizenHistoryStatus.empty : CitizenHistoryStatus.ready;
    } on ApiException catch (error) {
      errorMessage = error.message;
      status = CitizenHistoryStatus.error;
    } finally {
      _requestInFlight = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_requestInFlight || !hasNextPage) return;
    _requestInFlight = true;
    status = CitizenHistoryStatus.loadingMore;
    notifyListeners();
    try {
      final page = await repository.getList(filters: filters, page: ((meta['current_page'] as num?)?.toInt() ?? 1) + 1);
      items.addAll(page.items);
      meta = page.meta;
      links = page.links;
      status = items.isEmpty ? CitizenHistoryStatus.empty : CitizenHistoryStatus.ready;
    } on ApiException catch (error) {
      errorMessage = error.message;
      status = CitizenHistoryStatus.error;
    } finally {
      _requestInFlight = false;
      notifyListeners();
    }
  }

  Future<void> applyFilters(CitizenHistoryFilters nextFilters) async {
    filters = nextFilters;
    await load(refresh: true);
  }
}
