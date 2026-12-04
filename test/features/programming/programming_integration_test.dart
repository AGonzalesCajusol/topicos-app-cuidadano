import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/network/api_client.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';
import 'package:topicos_ciudadano/features/auth/data/models/citizen_model.dart';
import 'package:topicos_ciudadano/features/programming/application/programming_controller.dart';
import 'package:topicos_ciudadano/features/programming/data/models/programming_models.dart';
import 'package:topicos_ciudadano/features/programming/data/repositories/programming_repository.dart';
import 'package:topicos_ciudadano/main.dart';

import '../../support/test_dependencies.dart';

Map<String, dynamic> programmingData({
  required int id,
  required String date,
  int zoneId = 1,
  String status = 'Programado',
}) {
  return {
    'id': id,
    'zone_id': zoneId,
    'zone': 'Sector 0$zoneId',
    'date': date,
    'shift': 'Tarde',
    'hours': '13:00 - 20:00',
    'vehicle': 'Camion recolector',
    'plate': 'ABC-123',
    'status': status,
    'route_started': status == 'Iniciado' || status == 'Finalizado',
    'route_finished': status == 'Finalizado',
    'started_at': null,
    'finished_at': null,
  };
}

class ProgrammingScenario {
  int zoneId = 1;

  bool fail = false;
  bool many = false;
  bool duplicateSecondPage = false;
  bool incorrectMonth = false;
  bool unauthorized = false;

  final requests = <Uri>[];

  http.Response response(Map<String, dynamic> data, [int status = 200]) {
    return http.Response(
      jsonEncode(data),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  Future<http.Response> handle(http.Request request) async {
    expect(request.method, 'GET');

    expect(request.headers['authorization'], 'Bearer test-token');

    requests.add(request.url);

    if (unauthorized) {
      return response({
        'success': false,
        'message': 'Sesion no autorizada.',
      }, 401);
    }

    if (fail) {
      return response({
        'success': false,
        'message': 'Servicio temporalmente no disponible.',
      }, 503);
    }

    final query = request.url.queryParameters;

    final daily = request.url.path.endsWith('/hoy');

    final month = incorrectMonth ? '2026-10' : query['month'] ?? '2026-11';

    final start = DateTime.parse('$month-01T00:00:00Z');

    final end = DateTime.utc(start.year, start.month + 1, 0);

    final from = daily ? '2026-11-30' : calendarDate(start);

    final to = daily ? '2026-11-30' : calendarDate(end);

    final status = query['status'];

    final page = int.parse(query['page'] ?? '1');
    final perPage = int.parse(query['per_page'] ?? '100');

    final data = <Map<String, dynamic>>[
      programmingData(id: 11, date: '2026-11-30'),
      programmingData(id: 12, date: '2026-12-01'),
      programmingData(id: 13, date: '2026-12-02', status: 'Reprogramado'),
      programmingData(id: 21, date: '2026-11-30', zoneId: 2),
    ];

    if (many) {
      data.addAll(
        List.generate(
          101,
          (index) => programmingData(id: 1000 + index, date: '2026-12-03'),
        ),
      );
    }

    final matches = data.where((item) {
      final date = item['date'] as String;

      return item['zone_id'] == zoneId &&
          date.compareTo(from) >= 0 &&
          date.compareTo(to) <= 0 &&
          (status == null || item['status'] == status);
    }).toList();

    final total = matches.length;

    final pages = total == 0 ? 1 : (total + perPage - 1) ~/ perPage;

    final items = matches.skip((page - 1) * perPage).take(perPage).toList();

    if (duplicateSecondPage && page == 2 && items.isNotEmpty) {
      items[0] = matches.first;
    }

    return response({
      'success': true,
      'message': 'Programaciones obtenidas.',
      'zone': {'id': zoneId, 'name': 'Sector 0$zoneId'},
      'today': '2026-11-30',
      'timezone': 'America/Lima',
      'filters': {'from': from, 'to': to, 'status': status},
      'has_programming': total > 0,
      'total': total,
      'data': items,
      'pagination': {
        'current_page': page,
        'last_page': pages,
        'per_page': perPage,
        'total': total,
        'has_more_pages': page < pages,
      },
    });
  }
}

class ProgrammingProfileRepository extends NoNetworkRepository {
  ProgrammingProfileRepository(this.scenario);

  final ProgrammingScenario scenario;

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
  late ProgrammingScenario scenario;
  late ApiClient api;
  late LaravelProgrammingRepository repository;
  late TestTokenStorage storage;

  setUp(() {
    scenario = ProgrammingScenario();

    api = ApiClient(
      client: MockClient(scenario.handle),
      baseUri: Uri.parse('https://example.com/api/v1/ciudadano'),
    );

    repository = LaravelProgrammingRepository(api);

    storage = TestTokenStorage(token: 'test-token');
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

  test('model preserves calendar date and route status', () {
    final model = ProgrammingModel.fromJson(
      programmingData(id: 1, date: '2026-12-02', status: 'Reprogramado'),
    );

    expect(model.id, 1);
    expect(model.zoneId, 1);
    expect(calendarDate(model.date), '2026-12-02');

    expect(model.status, ProgrammingStatus.rescheduled);

    expect(model.hours, '13:00 - 20:00');
    expect(model.isActive, isFalse);
  });

  test('model rejects invalid calendar date', () {
    expect(
      () =>
          ProgrammingModel.fromJson(programmingData(id: 1, date: '2026-02-30')),
      throwsA(isA<ApiException>()),
    );
  });

  test('repository loads server current month', () async {
    final result = await repository.month(token: 'test-token', month: null);

    expect(result.items.length, 1);

    expect(calendarDate(result.today), '2026-11-30');

    expect(calendarDate(result.from), '2026-11-01');

    expect(
      scenario.requests.single.queryParameters.containsKey('month'),
      isFalse,
    );
  });

  test('repository sends month and status filter', () async {
    final result = await repository.month(
      token: 'test-token',
      month: DateTime.utc(2026, 12),
      status: ProgrammingStatus.rescheduled,
    );

    expect(result.items.length, 1);
    expect(result.items.single.id, 13);

    final query = scenario.requests.single.queryParameters;

    expect(query['month'], '2026-12');
    expect(query['status'], 'Reprogramado');
  });

  test('repository loads every page', () async {
    scenario.many = true;

    final result = await repository.month(
      token: 'test-token',
      month: DateTime.utc(2026, 12),
    );

    expect(result.items.length, 103);
    expect(scenario.requests.length, 2);

    expect(result.items.map((item) => item.id).toSet().length, 103);

    expect(scenario.requests.last.queryParameters['page'], '2');
  });

  test('repository rejects duplicate paginated records', () async {
    scenario.many = true;
    scenario.duplicateSecondPage = true;

    await expectLater(
      repository.month(token: 'test-token', month: DateTime.utc(2026, 12)),
      throwsA(isA<ApiException>()),
    );
  });

  test('repository rejects unexpected calendar month', () async {
    scenario.incorrectMonth = true;

    await expectLater(
      repository.month(token: 'test-token', month: DateTime.utc(2026, 12)),
      throwsA(isA<ApiException>()),
    );
  });

  test('repository loads only today', () async {
    final result = await repository.today(token: 'test-token');

    expect(result.items.single.id, 11);
    expect(result.from, result.today);
    expect(result.to, result.today);

    expect(scenario.requests.single.path, endsWith('/programaciones/hoy'));
  });

  test('controller navigates months and selects dates', () async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createProgrammingController()!;

    addTearDown(controller.dispose);

    await controller.loadMonth(null);

    expect(controller.status, ProgrammingLoadStatus.loaded);

    expect(controller.selectedDate, DateTime.utc(2026, 11, 30));

    await controller.nextMonth();

    expect(controller.month, DateTime.utc(2026, 12));

    expect(controller.markedDates, {'2026-12-01', '2026-12-02'});

    controller.selectDate(DateTime.utc(2026, 12, 2));

    expect(controller.selectedItems.single.id, 13);

    await controller.applyFilter(ProgrammingStatus.programmed);

    expect(controller.items.single.id, 12);
    expect(controller.selectedItems, isEmpty);

    await controller.applyFilter(null);

    expect(controller.selectedItems.single.id, 13);

    await controller.previousMonth();

    expect(controller.month, DateTime.utc(2026, 11));

    expect(controller.selectedItems.single.id, 11);
  });

  test('controller loads tomorrow even when it is in the next month', () async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createProgrammingController()!;

    addTearDown(controller.dispose);

    await controller.loadMonth(null);
    await controller.loadTomorrow();

    expect(controller.viewMode, ProgrammingViewMode.tomorrow);
    expect(controller.selectedDate, DateTime.utc(2026, 12, 1));
    expect(controller.selectedItems.single.id, 12);
  });

  test('controller combines current and next month for upcoming services', () async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createProgrammingController()!;

    addTearDown(controller.dispose);

    await controller.loadUpcoming();

    expect(controller.viewMode, ProgrammingViewMode.upcoming);
    expect(controller.upcomingItems.map((item) => item.id), [11, 12, 13]);
    expect(scenario.requests.length, 2);
  });

  test('controller clears old data when zone changes', () async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createProgrammingController()!;

    addTearDown(controller.dispose);

    await controller.loadToday();

    expect(controller.items.single.zoneId, 1);

    scenario.zoneId = 2;

    await deps.auth.runAuthenticated<int>(
      (_) async => 2,
      zoneIdFromResult: (result) => result,
    );

    expect(controller.items, isEmpty);

    expect(controller.status, ProgrammingLoadStatus.initial);

    await controller.loadToday();

    expect(controller.items.single.zoneId, 2);
    expect(controller.items.single.id, 21);
  });

  test('controller recovers after a server error', () async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createProgrammingController()!;

    addTearDown(controller.dispose);

    scenario.fail = true;

    await controller.loadToday();

    expect(controller.status, ProgrammingLoadStatus.error);

    expect(controller.error, isNotNull);
    expect(controller.items, isEmpty);

    scenario.fail = false;

    await controller.refresh();

    expect(controller.status, ProgrammingLoadStatus.loaded);

    expect(controller.error, isNull);
    expect(controller.items.single.id, 11);
  });

  test('unauthorized request invalidates citizen session', () async {
    final deps = dependencies();

    addTearDown(deps.dispose);

    await deps.auth.restoreSession();

    final controller = deps.createProgrammingController()!;

    addTearDown(controller.dispose);

    scenario.unauthorized = true;

    await controller.loadToday();

    expect(deps.auth.isAuthenticated, isFalse);
    expect(storage.token, isNull);
    expect(controller.items, isEmpty);
  });

  testWidgets('home opens real calendar and allows date selection', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 950));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: dependencies),
    );

    await tester.pumpAndSettle();

    expect(find.text('Servicios de hoy'), findsOneWidget);

    expect(find.text('Servicio de recolección'), findsOneWidget);

    final calendarButton = find.text('Mis programaciones');

    await tester.ensureVisible(calendarButton);
    await tester.tap(calendarButton);
    await tester.pumpAndSettle();

    expect(find.text('Noviembre 2026'), findsOneWidget);

    final next = find.byTooltip('Mes siguiente');

    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();

    expect(find.text('Diciembre 2026'), findsOneWidget);

    final day = find.byKey(const ValueKey('calendar-2026-12-02'));

    await tester.ensureVisible(day);
    await tester.tap(day);
    await tester.pumpAndSettle();

    expect(find.text('Miércoles, 2 de diciembre'), findsOneWidget);

    expect(find.text('Reprogramado'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('home displays an empty state when zone has no services', (
    tester,
  ) async {
    scenario.zoneId = 5;

    await tester.binding.setSurfaceSize(const Size(430, 950));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: dependencies),
    );

    await tester.pumpAndSettle();

    expect(find.text('Sector 05'), findsOneWidget);

    expect(find.text('No hay servicios para hoy'), findsOneWidget);

    expect(find.text('Servicio de recolección'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('home automatically reloads after zone change', (tester) async {
    final deps = dependencies();

    await tester.binding.setSurfaceSize(const Size(430, 950));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: () => deps),
    );

    await tester.pumpAndSettle();

    expect(find.text('Sector 01'), findsWidgets);

    scenario.zoneId = 2;

    await deps.auth.runAuthenticated<int>(
      (_) async => 2,
      zoneIdFromResult: (result) => result,
    );

    await tester.pumpAndSettle();

    expect(find.text('Sector 01'), findsNothing);

    expect(find.text('Sector 02'), findsWidgets);

    expect(
      scenario.requests.where((uri) => uri.path.endsWith('/hoy')).length,
      2,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
