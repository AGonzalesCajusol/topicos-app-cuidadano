import '../../../programming/data/models/programming_models.dart';
import '../../../programming/data/models/programming_detail_model.dart';
import '../../../rating/data/models/rating_models.dart';
import '../../../tracking/data/models/tracking_models.dart';

Map<String, dynamic> _map(Object? value) {
  if (value is! Map<String, dynamic>) {
    invalidProgrammingResponse();
  }
  return value;
}

int _integer(Object? value, {int minimum = 0}) {
  if (value is! int || value < minimum) {
    invalidProgrammingResponse();
  }
  return value;
}

bool _boolean(Object? value) {
  if (value is! bool) {
    invalidProgrammingResponse();
  }
  return value;
}

Map<String, dynamic> _response(Object? value) {
  final json = _map(value);

  if (json['success'] != true || json['timezone'] != 'America/Lima') {
    invalidProgrammingResponse();
  }

  return json;
}

class HistoryPagination {
  const HistoryPagination._({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
    required this.hasMorePages,
  });

  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;
  final bool hasMorePages;

  factory HistoryPagination.fromJson(Object? value) {
    final data = _map(value);

    final current = _integer(data['current_page'], minimum: 1);

    final last = _integer(data['last_page'], minimum: 1);
    final perPage = _integer(data['per_page'], minimum: 1);
    final total = _integer(data['total']);
    final more = _boolean(data['has_more_pages']);

    final expectedLast = total == 0 ? 1 : (total + perPage - 1) ~/ perPage;

    if (last != expectedLast || more != (current < last)) {
      invalidProgrammingResponse();
    }

    return HistoryPagination._(
      currentPage: current,
      lastPage: last,
      perPage: perPage,
      total: total,
      hasMorePages: more,
    );
  }

  void validateCount(int count) {
    final remaining = total - (currentPage - 1) * perPage;

    final expected = remaining <= 0
        ? 0
        : remaining > perPage
        ? perPage
        : remaining;

    if (count != expected) {
      invalidProgrammingResponse();
    }
  }
}

class HistoryItem {
  const HistoryItem._({required this.programming, required this.ratingStars});

  final ProgrammingModel programming;
  final int? ratingStars;

  bool get alreadyRated => ratingStars != null;
  bool get canRate => !alreadyRated;

  factory HistoryItem.fromJson(Object? value) {
    final data = _map(value);
    final programming = ProgrammingModel.fromJson(data);

    final stars = data['rating_stars'];
    final rated = _boolean(data['already_rated']);
    final canRate = _boolean(data['can_rate']);

    if (!programming.isFinished ||
        !data.containsKey('rating_stars') ||
        (stars != null && (stars is! int || stars < 1 || stars > 5)) ||
        rated != (stars != null) ||
        canRate == rated) {
      invalidProgrammingResponse();
    }

    return HistoryItem._(programming: programming, ratingStars: stars as int?);
  }
}

class HistoryListModel {
  const HistoryListModel._({
    required this.zoneId,
    required this.zoneName,
    required this.from,
    required this.to,
    required this.items,
    required this.pagination,
  });

  final int zoneId;
  final String zoneName;
  final String? from;
  final String? to;
  final List<HistoryItem> items;
  final HistoryPagination pagination;

  factory HistoryListModel.fromJson(Object? value) {
    final json = _response(value);
    final zone = _map(json['zone']);
    final filters = _map(json['filters']);

    final zoneId = _integer(zone['id'], minimum: 1);
    final zoneName = zone['name'];

    final from = filters['from'];
    final to = filters['to'];

    final raw = json['data'];

    if (zoneName is! String ||
        zoneName.trim().isEmpty ||
        raw is! List ||
        !filters.containsKey('from') ||
        !filters.containsKey('to') ||
        (from != null && from is! String) ||
        (to != null && to is! String) ||
        (from == null) != (to == null)) {
      invalidProgrammingResponse();
    }

    final items = raw.map(HistoryItem.fromJson).toList();

    final ids = <int>{};

    for (final item in items) {
      if (item.programming.zoneId != zoneId || !ids.add(item.programming.id)) {
        invalidProgrammingResponse();
      }
    }

    final pagination = HistoryPagination.fromJson(json['pagination']);

    pagination.validateCount(items.length);

    if (pagination.total != _integer(json['total']) ||
        pagination.perPage > 100) {
      invalidProgrammingResponse();
    }

    return HistoryListModel._(
      zoneId: zoneId,
      zoneName: zoneName,
      from: from as String?,
      to: to as String?,
      items: List.unmodifiable(items),
      pagination: pagination,
    );
  }
}

class HistoryDetailModel {
  const HistoryDetailModel._({
    required this.detail,
    required this.rating,
    required this.route,
    required this.pagination,
  });

  final ProgrammingDetailModel detail;
  final CitizenRatingModel? rating;
  final List<TrackingPoint> route;
  final HistoryPagination pagination;

  int get programmingId => detail.id;
  int get zoneId => detail.zoneId;

  bool get canRate => rating == null;

  factory HistoryDetailModel.fromJson(Object? value) {
    final json = _response(value);
    final data = _map(json['data']);

    final detail = ProgrammingDetailModel.fromJson(json);

    final rating = data['rating'] == null
        ? null
        : CitizenRatingModel.fromJson(data['rating']);

    if (!detail.isFinished ||
        !data.containsKey('rating') ||
        _boolean(data['already_rated']) != (rating != null) ||
        _boolean(data['can_rate']) != (rating == null)) {
      invalidProgrammingResponse();
    }

    final raw = data['route'];

    if (raw is! List || raw.length > 500) {
      invalidProgrammingResponse();
    }

    final route = raw.map(TrackingPoint.fromJson).toList();

    var previousId = 0;

    for (final point in route) {
      if (point.id <= previousId) {
        invalidProgrammingResponse();
      }

      previousId = point.id;
    }

    final pagination = HistoryPagination.fromJson(data['route_pagination']);

    pagination.validateCount(route.length);

    if (pagination.perPage != 500 ||
        _integer(data['point_count']) != route.length ||
        _integer(data['route_total']) != pagination.total) {
      invalidProgrammingResponse();
    }

    return HistoryDetailModel._(
      detail: detail,
      rating: rating,
      route: List.unmodifiable(route),
      pagination: pagination,
    );
  }
}
