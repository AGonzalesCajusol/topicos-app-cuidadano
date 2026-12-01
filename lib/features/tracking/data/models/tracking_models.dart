import 'package:latlong2/latlong.dart';

import '../../../programming/data/models/programming_models.dart';
import '../../../programming/data/models/programming_detail_model.dart';

enum TrackingState {
  pending,
  waitingLocation,
  live,
  stale,
  finished;

  static TrackingState fromApi(Object? value) {
    return switch (value) {
      'pending' => TrackingState.pending,
      'waiting_location' => TrackingState.waitingLocation,
      'live' => TrackingState.live,
      'stale' => TrackingState.stale,
      'finished' => TrackingState.finished,
      _ => invalidProgrammingResponse(),
    };
  }
}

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

double _number(Object? value, double min, double max) {
  if (value is! num || !value.isFinite || value < min || value > max) {
    invalidProgrammingResponse();
  }

  return value.toDouble();
}

DateTime _timestamp(Object? value) {
  if (value is! String || !RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(value)) {
    invalidProgrammingResponse();
  }

  final parsed = DateTime.tryParse(value);

  if (parsed == null) {
    invalidProgrammingResponse();
  }

  return parsed;
}

class TrackingPoint {
  const TrackingPoint({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.recordedAt,
  });

  final int id;
  final double latitude;
  final double longitude;
  final double? accuracy;
  final DateTime recordedAt;

  LatLng get position => LatLng(latitude, longitude);

  factory TrackingPoint.fromJson(Object? value) {
    final data = _map(value);

    return TrackingPoint(
      id: _integer(data['id'], minimum: 1),
      latitude: _number(data['latitude'], -90, 90),
      longitude: _number(data['longitude'], -180, 180),
      accuracy: data['accuracy'] == null
          ? null
          : _number(data['accuracy'], 0, 10000),
      recordedAt: _timestamp(data['recorded_at']),
    );
  }

  bool sameAs(TrackingPoint other) {
    return id == other.id &&
        latitude == other.latitude &&
        longitude == other.longitude &&
        accuracy == other.accuracy &&
        recordedAt.isAtSameMomentAs(other.recordedAt);
  }
}

class TrackingModel {
  const TrackingModel._({
    required this.programming,
    required this.state,
    required this.isActive,
    required this.hasLocation,
    required this.isStale,
    required this.locationAgeSeconds,
    required this.pollIntervalSeconds,
    required this.staleAfterSeconds,
    required this.serverTime,
    required this.latestLocation,
    required this.perimeter,
    required this.route,
    required this.routeTruncated,
  });

  final ProgrammingModel programming;
  final TrackingState state;

  final bool isActive;
  final bool hasLocation;
  final bool isStale;

  final int? locationAgeSeconds;
  final int pollIntervalSeconds;
  final int staleAfterSeconds;

  final DateTime serverTime;

  final TrackingPoint? latestLocation;
  final List<LatLng> perimeter;
  final List<TrackingPoint> route;

  final bool routeTruncated;

  int get programmingId => programming.id;
  int get zoneId => programming.zoneId;
  int get pointCount => route.length;

  bool get isFinished => state == TrackingState.finished;

  List<LatLng> get routePositions =>
      List.unmodifiable(route.map((point) => point.position));

  factory TrackingModel.fromJson(Object? value) {
    final response = _map(value);

    if (response['success'] != true || response['timezone'] != 'America/Lima') {
      invalidProgrammingResponse();
    }

    final data = _map(response['data']);

    final programming = ProgrammingModel.fromJson({
      ...data,
      'id': data['programming_id'],
    });

    final state = TrackingState.fromApi(data['tracking_state']);

    final active = _boolean(data['is_active']);
    final hasLocation = _boolean(data['has_location']);
    final stale = _boolean(data['is_stale']);
    final truncated = _boolean(data['route_truncated']);

    final age = data['location_age_seconds'] == null
        ? null
        : _integer(data['location_age_seconds']);

    final poll = _integer(data['poll_interval_seconds'], minimum: 1);

    final staleAfter = _integer(data['stale_after_seconds'], minimum: 1);

    final serverTime = _timestamp(data['server_time']);

    if (poll != 15 || staleAfter != 120) {
      invalidProgrammingResponse();
    }

    final rawRoute = data['route'];

    if (rawRoute is! List || rawRoute.length > 500) {
      invalidProgrammingResponse();
    }

    final route = rawRoute.map(TrackingPoint.fromJson).toList(growable: false);

    final latest = data['latest_location'] == null
        ? null
        : TrackingPoint.fromJson(data['latest_location']);

    if (_integer(data['point_count']) != route.length ||
        hasLocation != (latest != null) ||
        hasLocation != route.isNotEmpty ||
        hasLocation != (age != null) ||
        stale != (age != null && age > staleAfter) ||
        (truncated && route.length != 500)) {
      invalidProgrammingResponse();
    }

    int previousId = 0;

    for (final point in route) {
      if (point.id <= previousId || point.recordedAt.isAfter(serverTime)) {
        invalidProgrammingResponse();
      }

      previousId = point.id;
    }

    if (latest != null && !latest.sameAs(route.last)) {
      invalidProgrammingResponse();
    }

    final expectedActive = programming.isActive && programming.routeStarted;

    if (active != expectedActive) {
      invalidProgrammingResponse();
    }

    final expectedState = programming.isFinished
        ? TrackingState.finished
        : !active
        ? TrackingState.pending
        : !hasLocation
        ? TrackingState.waitingLocation
        : stale
        ? TrackingState.stale
        : TrackingState.live;

    if (state != expectedState || (!active && hasLocation)) {
      invalidProgrammingResponse();
    }

    return TrackingModel._(
      programming: programming,
      state: state,
      isActive: active,
      hasLocation: hasLocation,
      isStale: stale,
      locationAgeSeconds: age,
      pollIntervalSeconds: poll,
      staleAfterSeconds: staleAfter,
      serverTime: serverTime,
      latestLocation: latest,
      perimeter: List.unmodifiable(
        ProgrammingDetailModel.parsePerimeter(data['perimeter']),
      ),
      route: List.unmodifiable(route),
      routeTruncated: truncated,
    );
  }
}
