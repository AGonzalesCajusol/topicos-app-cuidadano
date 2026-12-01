import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';

import '../models/programming_models.dart';
import '../models/programming_detail_model.dart';
import '../../../history/data/models/history_models.dart';
import '../../../rating/data/models/rating_models.dart';
import '../../../tracking/data/models/tracking_models.dart';

abstract interface class ProgrammingRepository {
  Future<HistoryListModel> history({
    required String token,
    String? from,
    String? to,
    int page = 1,
  });

  Future<HistoryDetailModel> historyDetail({
    required String token,
    required int programmingId,
    int routePage = 1,
  });

  Future<RatingModel> getRating({
    required String token,
    required int programmingId,
  });

  Future<RatingModel> submitRating({
    required String token,
    required int programmingId,
    required int stars,
    String? comment,
  });

  Future<TrackingModel> tracking({
    required String token,
    required int programmingId,
  });

  Future<ProgrammingDetailModel> detail({
    required String token,
    required int programmingId,
  });

  Future<ProgrammingCollection> month({
    required String token,
    required DateTime? month,
    ProgrammingStatus? status,
  });

  Future<ProgrammingCollection> today({required String token});
}

class LaravelProgrammingRepository implements ProgrammingRepository {
  LaravelProgrammingRepository(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<HistoryListModel> history({
    required String token,
    String? from,
    String? to,
    int page = 1,
  }) async {
    final response = await _apiClient.get(
      'historial',
      token: token,
      queryParameters: {
        'page': '$page',
        'per_page': '20',
        'from': ?from,
        'to': ?to,
      },
    );

    final result = HistoryListModel.fromJson(response);

    if (result.pagination.currentPage != page ||
        result.from != from ||
        result.to != to) {
      invalidProgrammingResponse();
    }

    return result;
  }

  @override
  Future<HistoryDetailModel> historyDetail({
    required String token,
    required int programmingId,
    int routePage = 1,
  }) async {
    final response = await _apiClient.get(
      'historial/$programmingId',
      token: token,
      queryParameters: {'route_page': '$routePage'},
    );

    final result = HistoryDetailModel.fromJson(response);

    if (result.programmingId != programmingId ||
        result.pagination.currentPage != routePage) {
      invalidProgrammingResponse();
    }

    return result;
  }

  @override
  Future<RatingModel> getRating({
    required String token,
    required int programmingId,
  }) async {
    if (programmingId <= 0) {
      throw ArgumentError.value(programmingId, 'programmingId');
    }

    final json = await _apiClient.get(
      'programaciones/$programmingId/calificacion',
      token: token,
    );

    final result = RatingModel.fromJson(json);

    if (result.programmingId != programmingId) {
      invalidProgrammingResponse();
    }

    return result;
  }

  @override
  Future<RatingModel> submitRating({
    required String token,
    required int programmingId,
    required int stars,
    String? comment,
  }) async {
    if (programmingId <= 0 ||
        stars < 1 ||
        stars > 5 ||
        (comment != null && comment.runes.length > 500)) {
      throw ArgumentError('Calificacion no valida.');
    }

    final normalized = comment?.trim();

    final json = await _apiClient.post(
      'programaciones/$programmingId/calificacion',
      token: token,
      body: {
        'stars': stars,
        'comment': normalized == null || normalized.isEmpty ? null : normalized,
      },
    );

    final result = RatingModel.fromJson(json);

    if (result.programmingId != programmingId ||
        !result.alreadyRated ||
        result.canRate ||
        result.rating?.stars != stars) {
      invalidProgrammingResponse();
    }

    return result;
  }

  @override
  Future<TrackingModel> tracking({
    required String token,
    required int programmingId,
  }) async {
    if (programmingId <= 0) {
      throw ArgumentError.value(
        programmingId,
        'programmingId',
        'El identificador debe ser positivo.',
      );
    }

    final json = await _apiClient.get(
      'programaciones/$programmingId/seguimiento',
      token: token,
    );

    final result = TrackingModel.fromJson(json);

    if (result.programmingId != programmingId) {
      invalidProgrammingResponse();
    }

    return result;
  }

  @override
  Future<ProgrammingDetailModel> detail({
    required String token,
    required int programmingId,
  }) async {
    if (programmingId <= 0) {
      throw ArgumentError.value(
        programmingId,
        'programmingId',
        'El identificador debe ser positivo.',
      );
    }

    final json = await _apiClient.get(
      'programaciones/$programmingId',
      token: token,
    );

    final result = ProgrammingDetailModel.fromJson(json);

    if (result.id != programmingId) {
      invalidProgrammingResponse();
    }

    return result;
  }

  @override
  Future<ProgrammingCollection> month({
    required String token,
    required DateTime? month,
    ProgrammingStatus? status,
  }) {
    return _load(
      endpoint: 'programaciones',
      token: token,
      filters: {
        if (month != null) 'month': calendarMonth(month),
        if (status != null) 'status': status.apiValue,
      },
    );
  }

  @override
  Future<ProgrammingCollection> today({required String token}) {
    return _load(
      endpoint: 'programaciones/hoy',
      token: token,
      filters: const {},
    );
  }

  Future<ProgrammingCollection> _load({
    required String endpoint,
    required String token,
    required Map<String, String> filters,
  }) async {
    final items = <ProgrammingModel>[];
    final ids = <int>{};

    ProgrammingPageModel? firstPage;

    for (var page = 1; page <= 100; page++) {
      final json = await _apiClient.get(
        endpoint,
        token: token,
        queryParameters: {
          ...filters,
          'page': page.toString(),
          'per_page': '100',
        },
      );

      final result = ProgrammingPageModel.fromJson(json);

      final requestedStatus = filters['status'];

      if (result.statusFilter?.apiValue != requestedStatus) {
        invalidProgrammingResponse();
      }

      if (endpoint == 'programaciones/hoy') {
        if (result.from != result.today || result.to != result.today) {
          invalidProgrammingResponse();
        }
      } else {
        final requestedMonth = filters['month'] ?? calendarMonth(result.today);

        final expectedStart = DateTime.parse('$requestedMonth-01T00:00:00Z');

        final expectedEnd = DateTime.utc(
          expectedStart.year,
          expectedStart.month + 1,
          0,
        );

        if (result.from != expectedStart || result.to != expectedEnd) {
          invalidProgrammingResponse();
        }
      }

      firstPage ??= result;

      if (result.currentPage != page ||
          result.zoneId != firstPage.zoneId ||
          result.from != firstPage.from ||
          result.to != firstPage.to ||
          result.today != firstPage.today ||
          result.statusFilter != firstPage.statusFilter ||
          result.total != firstPage.total ||
          result.lastPage != firstPage.lastPage) {
        throw const ApiException(
          type: ApiErrorType.conflict,
          message: 'Las programaciones cambiaron. Actualiza la consulta.',
        );
      }

      for (final item in result.items) {
        if (!ids.add(item.id)) {
          invalidProgrammingResponse();
        }

        items.add(item);
      }

      if (!result.hasMorePages) {
        if (items.length != result.total) {
          invalidProgrammingResponse();
        }

        return ProgrammingCollection(firstPage, items);
      }
    }

    throw const ApiException(
      type: ApiErrorType.invalidResponse,
      message: 'La consulta contiene demasiadas programaciones.',
    );
  }
}
