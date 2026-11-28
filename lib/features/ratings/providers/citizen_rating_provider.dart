import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../models/citizen_rating_model.dart';
import '../repositories/citizen_rating_repository.dart';

enum CitizenRatingStatus { idle, loading, refreshing, ready, empty, loadingMore, error }

class CitizenRatingProvider extends ChangeNotifier {
  CitizenRatingProvider({required this.repository, this.filters = const CitizenRatingFilters()});

  final CitizenRatingRepository repository;
  CitizenRatingFilters filters;
  CitizenRatingStatus status = CitizenRatingStatus.idle;
  final List<CitizenRatingModel> items = [];
  Map<String, dynamic> meta = const {};
  Map<String, dynamic> links = const {};
  String? errorMessage;
  bool isSubmitting = false;
  bool _requestInFlight = false;

  bool get hasNextPage => (meta['current_page'] as num?)?.toInt() != null && (meta['current_page'] as num).toInt() < ((meta['last_page'] as num?)?.toInt() ?? 1);

  Future<CitizenRatingModel> create({required int programmingId, required int stars, String? comment}) async {
    if (isSubmitting) throw StateError('Ya se está enviando la calificación.');
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();
    try {
      final rating = await repository.create(programmingId: programmingId, stars: stars, comment: comment);
      items.removeWhere((item) => item.id == rating.id);
      items.insert(0, rating);
      return rating;
    } on ApiException catch (error) {
      errorMessage = error.message;
      rethrow;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> load({bool refresh = false}) async {
    if (_requestInFlight) return;
    _requestInFlight = true;
    status = items.isEmpty && !refresh ? CitizenRatingStatus.loading : CitizenRatingStatus.refreshing;
    errorMessage = null;
    if (refresh) items.clear();
    notifyListeners();
    try {
      final page = await repository.getList(filters: filters, page: 1);
      items..clear()..addAll(page.items);
      meta = page.meta;
      links = page.links;
      status = items.isEmpty ? CitizenRatingStatus.empty : CitizenRatingStatus.ready;
    } on ApiException catch (error) {
      errorMessage = error.message;
      status = CitizenRatingStatus.error;
    } finally {
      _requestInFlight = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_requestInFlight || !hasNextPage) return;
    _requestInFlight = true;
    status = CitizenRatingStatus.loadingMore;
    notifyListeners();
    try {
      final page = await repository.getList(filters: filters, page: ((meta['current_page'] as num?)?.toInt() ?? 1) + 1);
      items.addAll(page.items);
      meta = page.meta;
      links = page.links;
      status = CitizenRatingStatus.ready;
    } on ApiException catch (error) {
      errorMessage = error.message;
      status = CitizenRatingStatus.error;
    } finally {
      _requestInFlight = false;
      notifyListeners();
    }
  }

  Future<void> applyFilters(CitizenRatingFilters nextFilters) async {
    filters = nextFilters;
    await load(refresh: true);
  }
}
