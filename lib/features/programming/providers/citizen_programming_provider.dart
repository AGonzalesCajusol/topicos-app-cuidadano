import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../models/citizen_programming_model.dart';
import '../repositories/citizen_programming_repository.dart';

enum CitizenProgrammingStatus { idle, loading, refreshing, ready, empty, loadingMore, error }

class CitizenProgrammingProvider extends ChangeNotifier {
  CitizenProgrammingProvider({required this.repository, this.filters = const CitizenProgrammingFilters()});

  final CitizenProgrammingRepository repository;
  CitizenProgrammingFilters filters;
  CitizenProgrammingStatus status = CitizenProgrammingStatus.idle;
  final List<CitizenProgrammingModel> items = [];
  Map<String, dynamic> meta = const {};
  Map<String, dynamic> links = const {};
  String? errorMessage;
  bool _requestInFlight = false;

  bool get hasNextPage => (meta['current_page'] as num?)?.toInt() != null && (meta['current_page'] as num).toInt() < ((meta['last_page'] as num?)?.toInt() ?? 1);

  Future<void> load({bool refresh = false}) async {
    if (_requestInFlight) return;
    _requestInFlight = true;
    final firstLoad = items.isEmpty && !refresh;
    status = firstLoad ? CitizenProgrammingStatus.loading : CitizenProgrammingStatus.refreshing;
    errorMessage = null;
    if (refresh) items.clear();
    notifyListeners();
    try {
      final page = await repository.getList(filters: filters, page: 1);
      items..clear()..addAll(page.items);
      meta = page.meta;
      links = page.links;
      status = items.isEmpty ? CitizenProgrammingStatus.empty : CitizenProgrammingStatus.ready;
    } on ApiException catch (error) {
      errorMessage = error.message;
      status = CitizenProgrammingStatus.error;
    } finally {
      _requestInFlight = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_requestInFlight || !hasNextPage) return;
    _requestInFlight = true;
    status = CitizenProgrammingStatus.loadingMore;
    notifyListeners();
    try {
      final next = ((meta['current_page'] as num?)?.toInt() ?? 1) + 1;
      final page = await repository.getList(filters: filters, page: next);
      items.addAll(page.items);
      meta = page.meta;
      links = page.links;
      status = items.isEmpty ? CitizenProgrammingStatus.empty : CitizenProgrammingStatus.ready;
    } on ApiException catch (error) {
      errorMessage = error.message;
      status = CitizenProgrammingStatus.error;
    } finally {
      _requestInFlight = false;
      notifyListeners();
    }
  }

  Future<void> applyFilters(CitizenProgrammingFilters nextFilters) async {
    filters = nextFilters;
    await load(refresh: true);
  }
}
