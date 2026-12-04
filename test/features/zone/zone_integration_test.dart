import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/network/api_client.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';
import 'package:topicos_ciudadano/features/auth/data/models/citizen_model.dart';
import 'package:topicos_ciudadano/features/zone/data/models/citizen_location.dart';
import 'package:topicos_ciudadano/features/zone/data/models/zone_models.dart';
import 'package:topicos_ciudadano/features/zone/data/repositories/zone_repository.dart';
import 'package:topicos_ciudadano/features/zone/data/services/citizen_location_service.dart';
import 'package:topicos_ciudadano/main.dart';

import '../../support/test_dependencies.dart';
import 'citizen_location_service_test.dart' show FakeLocationGateway;

const location1 = CitizenLocation(
  latitude: -6.7475,
  longitude: -79.8425,
  accuracy: 12.5,
);

const location2 = CitizenLocation(
  latitude: -6.7475,
  longitude: -79.8275,
  accuracy: 10,
);

const outsideLocation = CitizenLocation(
  latitude: -6.7475,
  longitude: -79.90,
  accuracy: 12,
);

const boundaryLocation = CitizenLocation(
  latitude: -6.7475,
  longitude: -79.835,
  accuracy: 12,
);

Map<String, dynamic> zoneData(int id) {
  final west = id == 1 ? -79.85 : -79.835;
  final east = id == 1 ? -79.835 : -79.82;

  return {
    'id': id,
    'name': 'JLO - Sector 0$id',
    'description': 'Sector operativo de prueba.',
    'district_id': 1260,
    'perimeter': {
      'type': 'Polygon',
      'coordinates': [
        [
          [west, -6.75],
          [east, -6.75],
          [east, -6.745],
          [west, -6.745],
          [west, -6.75],
        ],
      ],
    },
  };
}

Map<String, dynamic> assignmentData(int id) {
  return {
    'id': id,
    'zone_id': id,
    ...(id == 1 ? location1 : location2).toJson(),
    'assigned_at': '2026-11-30T15:00:00.000000Z',
  };
}

class ZoneScenario {
  int? zoneId;
  bool unauthorized = false;
  bool confirmConflict = false;

  int detectCalls = 0;
  int confirmCalls = 0;

  Map<String, dynamic>? lastConfirmation;

  http.Response response(Map<String, dynamic> data, [int status = 200]) {
    return http.Response(
      jsonEncode(data),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  Future<http.Response> handle(http.Request request) async {
    expect(request.headers['authorization'], 'Bearer test-token');

    if (unauthorized) {
      return response({
        'success': false,
        'message': 'Sesión no autorizada.',
      }, 401);
    }

    final endpoint = request.url.path.replaceFirst('/api/v1/ciudadano/', '');

    switch (endpoint) {
      case 'zonas':
        expect(request.method, 'GET');

        return response({
          'success': true,
          'zones': [zoneData(1), zoneData(2)],
        });

      case 'zona':
        expect(request.method, 'GET');

        return response({
          'success': true,
          'zone': zoneId == null ? null : zoneData(zoneId!),
          'assignment': zoneId == null ? null : assignmentData(zoneId!),
        });

      case 'zonas/detectar':
        expect(request.method, 'POST');

        detectCalls++;

        final body = jsonDecode(request.body) as Map<String, dynamic>;

        final longitude = body['longitude'] as num;

        final matches = longitude == -79.835
            ? [zoneData(1), zoneData(2)]
            : longitude < -79.85 || longitude > -79.82
            ? <Map<String, dynamic>>[]
            : [zoneData(longitude < -79.835 ? 1 : 2)];

        final status = switch (matches.length) {
          0 => 'outside',
          1 => 'detected',
          _ => 'ambiguous',
        };

        return response({
          'success': true,
          'message': 'Resultado de detección.',
          'status': status,
          'location': body,
          'zone': matches.length == 1 ? matches.first : null,
          'matches': matches,
          'can_confirm': matches.length == 1,
        });

      case 'zonas/confirmar':
        expect(request.method, 'POST');

        confirmCalls++;

        final body = jsonDecode(request.body) as Map<String, dynamic>;

        lastConfirmation = body;

        if (confirmConflict || body['expected_zone_id'] != zoneId) {
          return response({
            'success': false,
            'message': 'Tu zona cambió.',
            'code': 'zone_changed',
            'zone_id': zoneId,
          }, 409);
        }

        final requestedZone = body['zone_id'] as int;

        final status = zoneId == null
            ? 'assigned'
            : zoneId == requestedZone
            ? 'unchanged'
            : 'changed';

        zoneId = requestedZone;

        return response({
          'success': true,
          'message': 'Zona confirmada correctamente.',
          'status': status,
          'zone_id': requestedZone,
          'zone': zoneData(requestedZone),
          'assignment': assignmentData(requestedZone),
        });

      default:
        throw StateError('Endpoint inesperado: $endpoint');
    }
  }
}

class ZoneProfileRepository extends NoNetworkRepository {
  ZoneProfileRepository(this.scenario);

  final ZoneScenario scenario;

  @override
  Future<CitizenModel> profile({required String token}) async {
    expect(token, 'test-token');

    return CitizenModel.fromJson({
      'id': 1,
      'dni': '00000001',
      'first_name': 'Ciudadano',
      'last_name': 'Prueba',
      'full_name': 'Ciudadano Prueba',
      'email': 'ciudadano@example.com',
      'zone_id': scenario.zoneId,
    });
  }
}

void main() {
  late ZoneScenario scenario;
  late ApiClient api;
  late LaravelZoneRepository repository;
  late FakeLocationGateway gateway;
  late TestTokenStorage storage;

  setUp(() {
    scenario = ZoneScenario();

    api = ApiClient(
      client: MockClient(scenario.handle),
      baseUri: Uri.parse('https://example.com/api/v1/ciudadano'),
    );

    repository = LaravelZoneRepository(api);

    gateway = FakeLocationGateway()..position = location1;

    storage = TestTokenStorage(token: 'test-token');
  });

  tearDown(() {
    api.close();
  });

  AppDependencies dependencies() {
    return AppDependencies.injected(
      repository: ZoneProfileRepository(scenario),
      storage: storage,
      zoneRepository: repository,
      locationService: CitizenLocationService(gateway: gateway),
    );
  }

  test('repository loads available and current zones', () async {
    final zones = await repository.availableZones(token: 'test-token');

    expect(zones.length, 2);

    expect(zones.first.id, 1);

    expect(zones.first.perimeter.first.latitude, -6.75);

    expect(zones.first.perimeter.first.longitude, -79.85);

    final current = await repository.currentZone(token: 'test-token');

    expect(current.zone, isNull);
    expect(current.assignment, isNull);
  });

  test('repository handles all GPS detection states', () async {
    final detected = await repository.detectZone(
      token: 'test-token',
      location: location1,
    );

    expect(detected.status, ZoneDetectionStatus.detected);
    expect(detected.zone?.id, 1);
    expect(detected.canConfirm, isTrue);

    final outside = await repository.detectZone(
      token: 'test-token',
      location: outsideLocation,
    );

    expect(outside.status, ZoneDetectionStatus.outside);
    expect(outside.canConfirm, isFalse);

    final boundary = await repository.detectZone(
      token: 'test-token',
      location: boundaryLocation,
    );

    expect(boundary.status, ZoneDetectionStatus.ambiguous);
    expect(boundary.matches.length, 2);
    expect(boundary.canConfirm, isFalse);
    expect(scenario.confirmCalls, 0);
  });

  test('repository sends correct confirmation payload', () async {
    final result = await repository.confirmZone(
      token: 'test-token',
      zoneId: 1,
      expectedZoneId: null,
      location: location1,
    );

    expect(result.status, ZoneConfirmationStatus.assigned);
    expect(result.zone.id, 1);
    expect(result.assignment.zoneId, 1);

    expect(scenario.lastConfirmation, {
      ...location1.toJson(),
      'zone_id': 1,
      'expected_zone_id': null,
    });
  });

  test('model rejects malformed polygon', () {
    final invalid = {
      ...zoneData(1),
      'perimeter': {'type': 'Polygon', 'coordinates': []},
    };

    expect(() => ZoneModel.fromJson(invalid), throwsA(isA<ApiException>()));
  });

  test('controller confirms zone and updates auth session', () async {
    final deps = dependencies();
    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    expect(deps.auth.needsZone, isTrue);

    final controller = deps.createZoneController();
    addTearDown(controller.dispose);

    await controller.load();

    expect(controller.current?.zone, isNull);
    expect(controller.canDetect, isTrue);

    await controller.detect();

    expect(controller.canConfirm, isTrue);

    await controller.confirm();

    expect(controller.confirmation?.zone.id, 1);
    expect(controller.current?.zone?.id, 1);
    expect(controller.detection, isNull);

    expect(deps.auth.citizen?.zoneId, 1);
    expect(deps.auth.needsZone, isFalse);

    expect(storage.token, 'test-token');
  });

  test('controller requires reload after confirmation conflict', () async {
    final deps = dependencies();
    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createZoneController();
    addTearDown(controller.dispose);

    await controller.load();
    await controller.detect();

    scenario.confirmConflict = true;

    await controller.confirm();

    expect(controller.apiError?.code, 'zone_changed');

    expect(controller.current, isNull);
    expect(controller.detection, isNull);
    expect(controller.canConfirm, isFalse);
    expect(controller.canDetect, isFalse);

    expect(deps.auth.isAuthenticated, isTrue);
    expect(deps.auth.needsZone, isTrue);

    scenario.confirmConflict = false;

    await controller.load();

    expect(controller.canDetect, isTrue);
  });

  test('unauthorized zone request invalidates the session', () async {
    final deps = dependencies();
    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createZoneController();
    addTearDown(controller.dispose);

    scenario.unauthorized = true;

    await controller.load();

    expect(deps.auth.isAuthenticated, isFalse);
    expect(storage.token, isNull);
    expect(storage.deletes, 1);
  });

  testWidgets('initial assignment opens home and profile allows zone change', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 950));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: dependencies),
    );

    await tester.pumpAndSettle();

    final detectButton = find.text('Detectar mi ubicación');

    expect(detectButton, findsOneWidget);

    await tester.ensureVisible(detectButton);
    await tester.tap(detectButton);
    await tester.pumpAndSettle();

    expect(find.text('JLO - Sector 01'), findsOneWidget);

    final confirmButton = find.text('Confirmar mi zona');

    await tester.ensureVisible(confirmButton);
    await tester.tap(confirmButton);
    await tester.pumpAndSettle();

    expect(scenario.zoneId, 1);

    expect(find.text('Mis programaciones'), findsOneWidget);

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    final manageButton = find.text('Consultar o cambiar mi zona');

    await tester.ensureVisible(manageButton);
    await tester.tap(manageButton);
    await tester.pumpAndSettle();

    expect(find.text('JLO - Sector 01'), findsOneWidget);

    gateway.position = location2;

    final changeButton = find.text('Cambiar mi zona');

    await tester.ensureVisible(changeButton);
    await tester.tap(changeButton);
    await tester.pumpAndSettle();

    expect(find.text('JLO - Sector 02'), findsOneWidget);

    await tester.ensureVisible(confirmButton);
    await tester.tap(confirmButton);
    await tester.pumpAndSettle();

    expect(find.text('¿Cambiar tu zona?'), findsOneWidget);

    await tester.tap(find.text('Confirmar cambio'));
    await tester.pumpAndSettle();

    expect(scenario.zoneId, 2);
    expect(scenario.confirmCalls, 2);

    expect(scenario.lastConfirmation?['expected_zone_id'], 1);

    expect(find.text('JLO - Sector 02'), findsOneWidget);

    await tester.ensureVisible(find.text('Cambiar zona manualmente'));
    await tester.tap(find.text('Cambiar zona manualmente'));
    await tester.pumpAndSettle();

    final searchField = find.byType(TextField);
    expect(searchField, findsOneWidget);
    await tester.enterText(searchField, 'Sector 01');
    await tester.pumpAndSettle();

    expect(find.text('JLO - Sector 01'), findsOneWidget);
    expect(find.text('JLO - Sector 02'), findsNothing);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('outside coverage cannot be confirmed', (tester) async {
    gateway.position = outsideLocation;

    await tester.binding.setSurfaceSize(const Size(430, 950));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: dependencies),
    );

    await tester.pumpAndSettle();

    final detectButton = find.text('Detectar mi ubicación');

    await tester.ensureVisible(detectButton);
    await tester.tap(detectButton);
    await tester.pumpAndSettle();

    expect(find.text('SIN COBERTURA'), findsOneWidget);

    expect(find.text('Confirmar mi zona'), findsNothing);

    expect(scenario.confirmCalls, 0);
    expect(scenario.zoneId, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
