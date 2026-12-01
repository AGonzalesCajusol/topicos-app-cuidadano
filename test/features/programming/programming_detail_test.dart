import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/network/api_client.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';
import 'package:topicos_ciudadano/features/programming/application/programming_detail_controller.dart';
import 'package:topicos_ciudadano/features/programming/data/models/programming_detail_model.dart';
import 'package:topicos_ciudadano/features/programming/data/models/programming_models.dart';
import 'package:topicos_ciudadano/features/programming/data/repositories/programming_repository.dart';

import '../../support/test_dependencies.dart';

import 'programming_integration_test.dart'
    show programmingData, ProgrammingScenario, ProgrammingProfileRepository;

Map<String, dynamic> detailResponse({
  int id = 15,
  int zoneId = 1,
  bool includePerimeter = true,
}) {
  return {
    'success': true,
    'message': 'Detalle obtenido correctamente.',
    'timezone': 'America/Lima',
    'data': {
      ...programmingData(
        id: id,
        date: '2026-12-01',
        zoneId: zoneId,
        status: 'Reprogramado',
      ),
      'driver': 'Conductor de prueba',
      'helpers': ['Ayudante de prueba 1', 'Ayudante de prueba 2'],
      'perimeter': includePerimeter
          ? {
              'type': 'Polygon',
              'coordinates': [
                [
                  [-79.85, -6.75],
                  [-79.835, -6.75],
                  [-79.835, -6.745],
                  [-79.85, -6.745],
                  [-79.85, -6.75],
                ],
              ],
            }
          : null,
    },
  };
}

void main() {
  late ProgrammingScenario scenario;
  late ApiClient api;
  late LaravelProgrammingRepository repository;
  late TestTokenStorage storage;

  late int responseStatus;
  late int responseId;
  late int responseZoneId;
  late int requests;

  setUp(() {
    scenario = ProgrammingScenario();

    responseStatus = 200;
    responseId = 15;
    responseZoneId = 1;
    requests = 0;

    storage = TestTokenStorage(token: 'test-token');

    api = ApiClient(
      baseUri: Uri.parse('https://example.com/api/v1/ciudadano'),
      client: MockClient((request) async {
        requests++;

        expect(request.method, 'GET');

        expect(request.url.path, '/api/v1/ciudadano/programaciones/15');

        expect(request.headers['authorization'], 'Bearer test-token');

        final body = responseStatus == 200
            ? detailResponse(id: responseId, zoneId: responseZoneId)
            : {
                'success': false,
                'message': 'No se pudo obtener el servicio.',
                'code': 'programming_not_found',
              };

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

  test('detail model contains people and programming', () {
    final result = ProgrammingDetailModel.fromJson(detailResponse());

    expect(result.id, 15);
    expect(result.zoneId, 1);

    expect(result.driver, 'Conductor de prueba');

    expect(result.helpers.length, 2);

    expect(result.programming.status, ProgrammingStatus.rescheduled);

    expect(calendarDate(result.programming.date), '2026-12-01');

    expect(result.programming.hours, '13:00 - 20:00');
  });

  test('detail converts GeoJSON coordinates correctly', () {
    final result = ProgrammingDetailModel.fromJson(detailResponse());

    expect(result.hasPerimeter, isTrue);
    expect(result.perimeter.length, 5);

    expect(result.perimeter.first.latitude, -6.75);

    expect(result.perimeter.first.longitude, -79.85);
  });

  test('detail supports missing perimeter', () {
    final result = ProgrammingDetailModel.fromJson(
      detailResponse(includePerimeter: false),
    );

    expect(result.hasPerimeter, isFalse);
    expect(result.perimeter, isEmpty);
    expect(result.driver, isNotNull);
  });

  test('malformed perimeter does not hide service data', () {
    final json = detailResponse();

    final data = json['data'] as Map<String, dynamic>;

    data['perimeter'] = {'type': 'Polygon', 'coordinates': []};

    final result = ProgrammingDetailModel.fromJson(json);

    expect(result.hasPerimeter, isFalse);
    expect(result.id, 15);
    expect(result.helpers.length, 2);
  });

  test('detail rejects malformed helpers', () {
    final json = detailResponse();

    final data = json['data'] as Map<String, dynamic>;

    data['helpers'] = [15];

    expect(
      () => ProgrammingDetailModel.fromJson(json),
      throwsA(isA<ApiException>()),
    );
  });

  test('repository requests correct programming detail', () async {
    final result = await repository.detail(
      token: 'test-token',
      programmingId: 15,
    );

    expect(result.id, 15);
    expect(requests, 1);
  });

  test('repository rejects mismatched programming id', () async {
    responseId = 99;

    await expectLater(
      repository.detail(token: 'test-token', programmingId: 15),
      throwsA(isA<ApiException>()),
    );
  });

  test('controller loads complete service information', () async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createProgrammingDetailController(15)!;

    addTearDown(controller.dispose);

    await controller.load();

    expect(controller.status, ProgrammingDetailStatus.loaded);

    expect(controller.detail?.id, 15);
    expect(controller.detail?.helpers.length, 2);
    expect(controller.error, isNull);
  });

  test('controller rejects detail from another zone', () async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createProgrammingDetailController(15)!;

    addTearDown(controller.dispose);

    responseZoneId = 2;

    await controller.load();

    expect(controller.status, ProgrammingDetailStatus.error);

    expect(controller.detail, isNull);
    expect(controller.error, isNotNull);

    expect(deps.auth.citizen?.zoneId, 1);
  });

  test('controller can retry after programming not found', () async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createProgrammingDetailController(15)!;

    addTearDown(controller.dispose);

    responseStatus = 404;

    await controller.load();

    expect(controller.status, ProgrammingDetailStatus.error);

    expect(controller.detail, isNull);
    expect(controller.error, isNotNull);

    responseStatus = 200;

    await controller.refresh();

    expect(controller.status, ProgrammingDetailStatus.loaded);

    expect(controller.detail?.id, 15);
    expect(requests, 2);
  });

  test('zone change removes previously loaded detail', () async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createProgrammingDetailController(15)!;

    addTearDown(controller.dispose);

    await controller.load();

    expect(controller.detail, isNotNull);

    scenario.zoneId = 2;

    await deps.auth.runAuthenticated<int>(
      (_) async => 2,
      zoneIdFromResult: (result) => result,
    );

    expect(controller.accessLost, isTrue);
    expect(controller.detail, isNull);
    expect(controller.canRequest, isFalse);

    await controller.load();

    expect(requests, 1);
  });

  test('unauthorized detail request invalidates session', () async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createProgrammingDetailController(15)!;

    addTearDown(controller.dispose);

    responseStatus = 401;

    await controller.load();

    expect(deps.auth.isAuthenticated, isFalse);
    expect(storage.token, isNull);
    expect(controller.detail, isNull);
    expect(controller.accessLost, isTrue);
  });
}
