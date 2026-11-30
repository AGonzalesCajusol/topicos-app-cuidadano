import '../../../../core/network/api_exception.dart';

Never invalidProgrammingResponse() {
  throw const ApiException(
    type: ApiErrorType.invalidResponse,
    message: 'No se pudo interpretar la información de los servicios.',
  );
}

Map<String, dynamic> _json(Object? value) {
  if (value is! Map<String, dynamic>) {
    invalidProgrammingResponse();
  }
  return value;
}

int _integer(Object? value, {int minimum = 1}) {
  if (value is! int || value < minimum) {
    invalidProgrammingResponse();
  }
  return value;
}

String _text(Object? value) {
  if (value is! String || value.trim().isEmpty) {
    invalidProgrammingResponse();
  }
  return value;
}

String? _optionalText(Object? value) {
  return value == null ? null : _text(value);
}

bool _boolean(Object? value) {
  if (value is! bool) {
    invalidProgrammingResponse();
  }
  return value;
}

String calendarDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');

  return '$year-$month-$day';
}

String calendarMonth(DateTime date) {
  return calendarDate(date).substring(0, 7);
}

DateTime _date(Object? value) {
  final text = _text(value);

  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
    invalidProgrammingResponse();
  }

  final parsed = DateTime.tryParse('${text}T00:00:00Z');

  if (parsed == null || calendarDate(parsed) != text) {
    invalidProgrammingResponse();
  }

  return parsed;
}

DateTime? _timestamp(Object? value) {
  if (value == null) return null;

  final text = _text(value);
  final parsed = DateTime.tryParse(text);

  if (parsed == null || !RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(text)) {
    invalidProgrammingResponse();
  }

  return parsed;
}

enum ProgrammingStatus {
  programmed('Programado', 'Programado'),
  rescheduled('Reprogramado', 'Reprogramado'),
  started('Iniciado', 'En recorrido'),
  finished('Finalizado', 'Finalizado');

  const ProgrammingStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ProgrammingStatus fromApi(Object? value) {
    for (final status in values) {
      if (status.apiValue == value) return status;
    }

    invalidProgrammingResponse();
  }
}

class ProgrammingModel {
  const ProgrammingModel._({
    required this.id,
    required this.zoneId,
    required this.zoneName,
    required this.date,
    required this.shift,
    required this.hours,
    required this.vehicle,
    required this.plate,
    required this.status,
    required this.routeStarted,
    required this.routeFinished,
    required this.startedAt,
    required this.finishedAt,
  });

  final int id;
  final int zoneId;
  final String zoneName;
  final DateTime date;

  final String? shift;
  final String? hours;
  final String? vehicle;
  final String? plate;

  final ProgrammingStatus status;

  final bool routeStarted;
  final bool routeFinished;

  final DateTime? startedAt;
  final DateTime? finishedAt;

  bool get isActive => status == ProgrammingStatus.started && !routeFinished;

  bool get isFinished => status == ProgrammingStatus.finished;

  factory ProgrammingModel.fromJson(Object? value) {
    final json = _json(value);

    return ProgrammingModel._(
      id: _integer(json['id']),
      zoneId: _integer(json['zone_id']),
      zoneName: _text(json['zone']),
      date: _date(json['date']),
      shift: _optionalText(json['shift']),
      hours: _optionalText(json['hours']),
      vehicle: _optionalText(json['vehicle']),
      plate: _optionalText(json['plate']),
      status: ProgrammingStatus.fromApi(json['status']),
      routeStarted: _boolean(json['route_started']),
      routeFinished: _boolean(json['route_finished']),
      startedAt: _timestamp(json['started_at']),
      finishedAt: _timestamp(json['finished_at']),
    );
  }
}

class ProgrammingPageModel {
  const ProgrammingPageModel._({
    required this.zoneId,
    required this.zoneName,
    required this.today,
    required this.from,
    required this.to,
    required this.statusFilter,
    required this.items,
    required this.total,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.hasMorePages,
  });

  final int zoneId;
  final String zoneName;
  final DateTime today;

  final DateTime from;
  final DateTime to;
  final ProgrammingStatus? statusFilter;

  final List<ProgrammingModel> items;

  final int total;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final bool hasMorePages;

  factory ProgrammingPageModel.fromJson(Object? value) {
    final json = _json(value);

    if (json['success'] != true || json['timezone'] != 'America/Lima') {
      invalidProgrammingResponse();
    }

    final zone = _json(json['zone']);
    final pagination = _json(json['pagination']);
    final filters = _json(json['filters']);

    final zoneId = _integer(zone['id']);

    final from = _date(filters['from']);
    final to = _date(filters['to']);

    final rawItems = json['data'];

    if (rawItems is! List || to.isBefore(from)) {
      invalidProgrammingResponse();
    }

    final items = rawItems
        .map(ProgrammingModel.fromJson)
        .toList(growable: false);

    final total = _integer(json['total'], minimum: 0);

    final currentPage = _integer(pagination['current_page']);

    final lastPage = _integer(pagination['last_page']);

    final perPage = _integer(pagination['per_page']);

    final hasMore = _boolean(pagination['has_more_pages']);

    final rawStatus = filters['status'];

    final statusFilter = rawStatus == null
        ? null
        : ProgrammingStatus.fromApi(rawStatus);

    if (_integer(pagination['total'], minimum: 0) != total ||
        _boolean(json['has_programming']) != (total > 0) ||
        hasMore != (currentPage < lastPage) ||
        perPage > 100 ||
        items.length > perPage ||
        items.length > total ||
        items.map((item) => item.id).toSet().length != items.length ||
        items.any(
          (item) =>
              item.zoneId != zoneId ||
              item.date.isBefore(from) ||
              item.date.isAfter(to) ||
              (statusFilter != null && item.status != statusFilter),
        )) {
      invalidProgrammingResponse();
    }

    return ProgrammingPageModel._(
      zoneId: zoneId,
      zoneName: _text(zone['name']),
      today: _date(json['today']),
      from: from,
      to: to,
      statusFilter: statusFilter,
      items: List.unmodifiable(items),
      total: total,
      currentPage: currentPage,
      lastPage: lastPage,
      perPage: perPage,
      hasMorePages: hasMore,
    );
  }
}

class ProgrammingCollection {
  ProgrammingCollection(this.page, List<ProgrammingModel> items)
    : items = List.unmodifiable(items);

  final ProgrammingPageModel page;
  final List<ProgrammingModel> items;

  int get zoneId => page.zoneId;
  String get zoneName => page.zoneName;
  DateTime get today => page.today;
  DateTime get from => page.from;
  DateTime get to => page.to;

  List<ProgrammingModel> forDate(DateTime date) {
    return items
        .where((item) {
          return calendarDate(item.date) == calendarDate(date);
        })
        .toList(growable: false);
  }
}
