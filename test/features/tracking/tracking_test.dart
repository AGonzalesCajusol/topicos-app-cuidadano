import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/network/api_client.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';
import 'package:topicos_ciudadano/features/programming/data/repositories/programming_repository.dart';
import 'package:topicos_ciudadano/features/tracking/application/tracking_controller.dart';
import 'package:topicos_ciudadano/features/tracking/data/models/tracking_models.dart';

import '../../support/test_dependencies.dart';

import '../programming/programming_integration_test.dart'
    show ProgrammingScenario, ProgrammingProfileRepository;

import '../programming/programming_detail_test.dart' show detailResponse;

Map<String, dynamic> trackingResponse({
  int programmingId = 15,
  int zoneId = 1,
  String state = 'live',
}) {
  final detail = detailResponse(id: programmingId, zoneId: zoneId);

  final data = Map<String, dynamic>.from(detail['data'] as Map);

  data.remove('id');
  data.remove('driver');
  data.remove('helpers');

  final active = ['live', 'stale', 'waiting_location'].contains(state);

  final finished = state == 'finished';

  final hasLocation = ['live', 'stale'].contains(state);

  final stale = state == 'stale';

  final age = hasLocation ? (stale ? 121 : 15) : null;

  final point = {
    'id': 1,
    'latitude': -6.745,
    'longitude': -79.842,
    'accuracy': 8.5,
    'recorded_at': stale
        ? '2026-12-01T09:57:59-05:00'
        : '2026-12-01T09:59:45-05:00',
  };

  return {
    'success': true,
    'timezone': 'America/Lima',
    'data': {
      ...data,
      'programming_id': programmingId,
      'status': finished
          ? 'Finalizado'
          : active
          ? 'Iniciado'
          : 'Programado',
      'route_started': active || finished,
      'route_finished': finished,
      'started_at': active || finished ? '2026-12-01T09:00:00-05:00' : null,
      'finished_at': finished ? '2026-12-01T10:00:00-05:00' : null,
      'tracking_state': state,
      'is_active': active,
      'has_location': hasLocation,
      'is_stale': stale,
      'location_age_seconds': age,
      'poll_interval_seconds': 15,
      'stale_after_seconds': 120,
      'server_time': '2026-12-01T10:00:00-05:00',
      'latest_location': hasLocation ? point : null,
      'route': hasLocation ? [point] : [],
      'point_count': hasLocation ? 1 : 0,
      'route_truncated': false,
    },
  };
}

void main() {
  late ApiClient api;
  late LaravelProgrammingRepository repository;
  late TestTokenStorage storage;
  late ProgrammingScenario scenario;

  late String state;
  late int responseId;
  late int responseZoneId;
  late int responseStatus;
  late int requests;

  setUp(() {
    scenario = ProgrammingScenario();

    state = 'live';
    responseId = 15;
    responseZoneId = 1;
    responseStatus = 200;
    requests = 0;

    storage = TestTokenStorage(token: 'test-token');

    api = ApiClient(
      baseUri: Uri.parse('https://example.com/api/v1/ciudadano'),
      client: MockClient((request) async {
        requests++;

        expect(request.method, 'GET');

        expect(
          request.url.path,
          '/api/v1/ciudadano/programaciones/15/seguimiento',
        );

        expect(request.headers['authorization'], 'Bearer test-token');

        final body = responseStatus == 200
            ? trackingResponse(
                programmingId: responseId,
                zoneId: responseZoneId,
                state: state,
              )
            : {'success': false, 'message': 'Seguimiento no disponible.'};

        return http.Response(
          jsonEncode(body),
          responseStatus,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    repository = LaravelProgrammingRepository(api);
  });

  tearDown(() {
    api.close();
  });

  AppDependencies dependencies() {
    return AppDependencies.injected(
      repository: ProgrammingProfileRepository(scenario),
      storage: storage,
      programmingRepository: repository,
    );
  }

  Future<TrackingController> createController() async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createTrackingController(15)!;

    addTearDown(controller.dispose);

    return controller;
  }

  test('tracking model parses live GPS data', () {
    final model = TrackingModel.fromJson(trackingResponse());

    expect(model.programmingId, 15);
    expect(model.zoneId, 1);
    expect(model.state, TrackingState.live);
    expect(model.isActive, isTrue);
    expect(model.hasLocation, isTrue);
    expect(model.isStale, isFalse);
    expect(model.locationAgeSeconds, 15);
    expect(model.latestLocation?.latitude, -6.745);
    expect(model.pointCount, 1);
    expect(model.perimeter.length, 5);
  });

  test('tracking model supports pending service', () {
    final model = TrackingModel.fromJson(trackingResponse(state: 'pending'));

    expect(model.state, TrackingState.pending);
    expect(model.isActive, isFalse);
    expect(model.latestLocation, isNull);
    expect(model.route, isEmpty);
  });

  test('tracking model waits for first GPS point', () {
    final model = TrackingModel.fromJson(
      trackingResponse(state: 'waiting_location'),
    );

    expect(model.state, TrackingState.waitingLocation);
    expect(model.isActive, isTrue);
    expect(model.hasLocation, isFalse);
    expect(model.latestLocation, isNull);
  });

  test('tracking model detects stale position', () {
    final model = TrackingModel.fromJson(trackingResponse(state: 'stale'));

    expect(model.state, TrackingState.stale);
    expect(model.isStale, isTrue);
    expect(model.locationAgeSeconds, 121);
  });

  test('tracking model supports finished service', () {
    final model = TrackingModel.fromJson(trackingResponse(state: 'finished'));

    expect(model.isFinished, isTrue);
    expect(model.isActive, isFalse);
    expect(model.route, isEmpty);
  });

  test('tracking model rejects inconsistent point count', () {
    final json = trackingResponse();

    final data = json['data'] as Map<String, dynamic>;

    data['point_count'] = 99;

    expect(() => TrackingModel.fromJson(json), throwsA(isA<ApiException>()));
  });

  test('tracking model rejects invalid latitude', () {
    final json = trackingResponse();

    final data = json['data'] as Map<String, dynamic>;

    final point = data['latest_location'] as Map<String, dynamic>;

    point['latitude'] = 100;

    expect(() => TrackingModel.fromJson(json), throwsA(isA<ApiException>()));
  });

  test('repository fetches correct tracking endpoint', () async {
    final model = await repository.tracking(
      token: 'test-token',
      programmingId: 15,
    );

    expect(model.programmingId, 15);
    expect(requests, 1);
  });

  test('repository rejects different programming id', () async {
    responseId = 99;

    await expectLater(
      repository.tracking(token: 'test-token', programmingId: 15),
      throwsA(isA<ApiException>()),
    );
  });

  test('controller enables polling for active service', () async {
    final controller = await createController();

    await controller.setVisible(true);

    expect(controller.status, TrackingLoadStatus.loaded);
    expect(controller.isPolling, isTrue);
    expect(controller.result?.state, TrackingState.live);
    expect(requests, 1);
  });

  test('controller stops polling after service finishes', () async {
    final controller = await createController();

    await controller.setVisible(true);

    state = 'finished';

    await controller.refresh();

    expect(controller.result?.isFinished, isTrue);
    expect(controller.isPolling, isFalse);
    expect(requests, 2);
  });

  test('hidden tracking controller does not request data', () async {
    final controller = await createController();

    await controller.setVisible(true);

    await controller.setVisible(false);

    await controller.refresh();

    expect(controller.isPolling, isFalse);
    expect(requests, 1);
  });

  test('controller rejects data from another zone', () async {
    final controller = await createController();

    responseZoneId = 2;

    await controller.setVisible(true);

    expect(controller.status, TrackingLoadStatus.error);
    expect(controller.result, isNull);
    expect(controller.isPolling, isFalse);
  });

  test('controller clears data after zone change', () async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createTrackingController(15)!;

    addTearDown(controller.dispose);

    await controller.setVisible(true);

    await deps.auth.runAuthenticated<int>(
      (_) async => 2,
      zoneIdFromResult: (result) => result,
    );

    expect(controller.accessLost, isTrue);
    expect(controller.result, isNull);
    expect(controller.isPolling, isFalse);
  });

  test('unauthorized tracking invalidates session', () async {
    final controller = await createController();

    responseStatus = 401;

    await controller.setVisible(true);

    expect(storage.token, isNull);
    expect(controller.result, isNull);
    expect(controller.accessLost, isTrue);
    expect(controller.isPolling, isFalse);
  });

  test('controller recovers after transient server failure', () async {
    final controller = await createController();

    await controller.setVisible(true);

    responseStatus = 503;

    await controller.refresh();

    expect(controller.status, TrackingLoadStatus.error);
    expect(controller.result, isNull);
    expect(controller.isPolling, isTrue);

    responseStatus = 200;

    await controller.refresh();

    expect(controller.status, TrackingLoadStatus.loaded);
    expect(controller.result?.state, TrackingState.live);
    expect(requests, 3);
  });
}
