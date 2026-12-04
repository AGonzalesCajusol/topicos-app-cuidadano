import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/network/api_client.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';

import 'package:topicos_ciudadano/features/programming/data/repositories/programming_repository.dart';
import 'package:topicos_ciudadano/features/history/application/history_controller.dart';
import 'package:topicos_ciudadano/features/history/data/models/history_models.dart';
import 'package:topicos_ciudadano/features/history/presentation/citizen_history_page.dart';
import 'package:topicos_ciudadano/features/history/presentation/citizen_history_detail_page.dart';
import 'package:topicos_ciudadano/features/history/presentation/widgets/history_map.dart';

import '../../support/test_dependencies.dart';

import '../programming/programming_integration_test.dart'
    show ProgrammingScenario, ProgrammingProfileRepository;

import '../programming/programming_detail_test.dart' show detailResponse;

Map<String, dynamic> historicalData({int zoneId = 1, bool rated = true}) {
  final response = detailResponse(id: 15, zoneId: zoneId);

  final data = Map<String, dynamic>.from(response['data'] as Map);

  return {
    ...data,
    'status': 'Finalizado',
    'route_started': true,
    'route_finished': true,
    'started_at': '2026-12-01T09:00:00-05:00',
    'finished_at': '2026-12-01T10:00:00-05:00',
    'already_rated': rated,
    'can_rate': !rated,
    'rating_stars': rated ? 5 : null,
  };
}

Map<String, dynamic> historyListResponse({
  int zoneId = 1,
  String? from,
  String? to,
  bool empty = false,
}) {
  return {
    'success': true,
    'timezone': 'America/Lima',
    'zone': {'id': zoneId, 'name': 'Sector $zoneId'},
    'filters': {'from': from, 'to': to},
    'total': empty ? 0 : 1,
    'data': [if (!empty) historicalData(zoneId: zoneId)],
    'pagination': {
      'current_page': 1,
      'last_page': 1,
      'per_page': 20,
      'total': empty ? 0 : 1,
      'has_more_pages': false,
    },
  };
}

Map<String, dynamic> historyDetailResponse({
  int zoneId = 1,
  bool rated = true,
  bool empty = false,
}) {
  final route = [
    if (!empty)
      {
        'id': 1,
        'latitude': -6.748,
        'longitude': -79.842,
        'accuracy': 8.5,
        'recorded_at': '2026-12-01T09:30:00-05:00',
      },
  ];

  return {
    'success': true,
    'timezone': 'America/Lima',
    'data': {
      ...historicalData(zoneId: zoneId, rated: rated),
      'rating': rated
          ? {
              'id': 1,
              'stars': 5,
              'comment': null,
              'created_at': '2026-12-01T10:30:00-05:00',
            }
          : null,
      'route': route,
      'point_count': route.length,
      'route_total': route.length,
      'route_pagination': {
        'current_page': 1,
        'last_page': 1,
        'per_page': 500,
        'total': route.length,
        'has_more_pages': false,
      },
    },
  };
}

void main() {
  late ApiClient api;
  late LaravelProgrammingRepository repository;
  late AppDependencies deps;

  late int zoneId;
  late bool empty;
  late bool rated;
  late int requests;
  late List<Uri> requestedUris;

  setUp(() {
    zoneId = 1;
    empty = false;
    rated = true;
    requests = 0;
    requestedUris = [];

    api = ApiClient(
      baseUri: Uri.parse('https://example.com/api/v1/ciudadano'),
      client: MockClient((request) async {
        requests++;
        requestedUris.add(request.url);

        expect(request.method, 'GET');

        expect(request.headers['authorization'], 'Bearer test-token');

        final path = request.url.path;
        final query = request.url.queryParameters;

        late final Map<String, dynamic> body;

        if (path.endsWith('/historial/15')) {
          body = historyDetailResponse(
            zoneId: zoneId,
            rated: rated,
            empty: empty,
          );
        } else {
          expect(path, '/api/v1/ciudadano/historial');

          body = historyListResponse(
            zoneId: zoneId,
            from: query['from'],
            to: query['to'],
            empty: empty,
          );
        }

        return http.Response(
          jsonEncode(body),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    repository = LaravelProgrammingRepository(api);

    deps = AppDependencies.injected(
      repository: ProgrammingProfileRepository(ProgrammingScenario()),
      storage: TestTokenStorage(token: 'test-token'),
      programmingRepository: repository,
    );
  });

  tearDown(() {
    deps.dispose();
    api.close();
  });

  Future<HistoryController> openController(int? id) async {
    await deps.auth.restoreSession();

    final controller = deps.createHistoryController(id)!;

    addTearDown(controller.dispose);

    return controller;
  }

  test('history model parses finished and rated service', () {
    final model = HistoryListModel.fromJson(historyListResponse());

    expect(model.items.single.programming.isFinished, isTrue);
    expect(model.items.single.ratingStars, 5);
    expect(model.items.single.canRate, isFalse);
  });

  test('history model accepts empty list', () {
    final model = HistoryListModel.fromJson(historyListResponse(empty: true));

    expect(model.items, isEmpty);
    expect(model.pagination.total, 0);
  });

  test('history rejects inconsistent pagination', () {
    final json = historyListResponse();

    (json['pagination'] as Map)['total'] = 99;

    expect(() => HistoryListModel.fromJson(json), throwsA(isA<ApiException>()));
  });

  test('history detail contains route and own rating', () {
    final model = HistoryDetailModel.fromJson(historyDetailResponse());

    expect(model.route.length, 1);
    expect(model.rating?.stars, 5);
    expect(model.canRate, isFalse);
  });

  test('history detail supports unavailable GPS data', () {
    final model = HistoryDetailModel.fromJson(
      historyDetailResponse(empty: true),
    );

    expect(model.route, isEmpty);
  });

  test('history detail allows unrated service', () {
    final model = HistoryDetailModel.fromJson(
      historyDetailResponse(rated: false),
    );

    expect(model.rating, isNull);
    expect(model.canRate, isTrue);
  });

  test('repository forwards date filters', () async {
    final model = await repository.history(
      token: 'test-token',
      from: '2026-12-01',
      to: '2026-12-31',
    );

    expect(model.from, '2026-12-01');
    expect(model.to, '2026-12-31');
    expect(requests, 1);
  });

  test('history controller rejects another zone', () async {
    final controller = await openController(null);

    zoneId = 2;

    await controller.loadList();

    expect(controller.list, isNull);
    expect(controller.error, isNotNull);
  });

  test('history clears information after zone change', () async {
    final controller = await openController(15);

    await controller.loadDetail();

    expect(controller.route.length, 1);

    await deps.auth.runAuthenticated<int>(
      (_) async => 2,
      zoneIdFromResult: (value) => value,
    );

    expect(controller.accessLost, isTrue);
    expect(controller.detail, isNull);
    expect(controller.route, isEmpty);
  });

  test('historical detail does not query unnecessary pages', () async {
    final controller = await openController(15);

    await controller.loadDetail();

    await controller.loadDetail(append: true);

    expect(requests, 1);
    expect(controller.route.length, 1);
  });

  Future<void> mount(WidgetTester tester, Widget page) async {
    await tester.binding.setSurfaceSize(const Size(430, 950));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await deps.auth.restoreSession();

    await tester.pumpWidget(MaterialApp(home: page));

    await tester.pumpAndSettle();
  }

  testWidgets('history list shows completed service', (tester) async {
    await mount(
      tester,
      Scaffold(
        body: CitizenHistoryPage(
          createController: (id) => deps.createHistoryController(id)!,
        ),
      ),
    );

    expect(find.text('Historial de recorridos'), findsOneWidget);
    expect(find.text('5/5 · Calificado'), findsOneWidget);
    expect(find.byKey(const ValueKey('history-detail-15')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('history offers clear date presets and queries last 30 days', (
    tester,
  ) async {
    await mount(
      tester,
      Scaffold(
        body: CitizenHistoryPage(
          createController: (id) => deps.createHistoryController(id)!,
        ),
      ),
    );

    expect(find.byKey(const ValueKey('history-filter-button')), findsOneWidget);
    expect(find.text('Todo'), findsNothing);
    expect(find.text('Este mes'), findsNothing);
    expect(find.text('Últimos 30 días'), findsNothing);
    expect(find.text('Elegir un día'), findsNothing);
    expect(find.text('Elegir un rango de fechas'), findsNothing);
    expect(find.text('¿Buscas una próxima recolección?'), findsNothing);
    expect(find.text('Ver próximas programaciones'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('history-filter-button')));
    await tester.pumpAndSettle();

    expect(find.text('Consultar recorridos por fecha'), findsOneWidget);
    expect(find.text('Todo'), findsOneWidget);
    expect(find.text('Este mes'), findsOneWidget);
    expect(find.text('Últimos 30 días'), findsOneWidget);
    expect(find.text('Elegir un mes'), findsOneWidget);
    expect(find.text('Seleccionar día y ver recorridos'), findsOneWidget);
    expect(find.text('Elegir un rango de fechas'), findsOneWidget);

    await tester.tap(find.text('Últimos 30 días'));
    await tester.pumpAndSettle();

    final query = requestedUris.last.queryParameters;
    final from = DateTime.parse(query['from']!);
    final to = DateTime.parse(query['to']!);

    expect(to.difference(from).inDays, 29);
    final limaNow = DateTime.now().toUtc().subtract(const Duration(hours: 5));
    final expectedToday = '${limaNow.year}-${limaNow.month.toString().padLeft(2, '0')}-${limaNow.day.toString().padLeft(2, '0')}';
    expect(query['to'], expectedToday);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('history lets citizen choose a day and loads only that day', (
    tester,
  ) async {
    await mount(
      tester,
      Scaffold(
        body: CitizenHistoryPage(
          createController: (id) => deps.createHistoryController(id)!,
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('history-filter-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seleccionar día y ver recorridos'));
    await tester.pumpAndSettle();

    expect(find.text('Selecciona el día del recorrido'), findsOneWidget);

    await tester.tap(find.text('Ver recorridos'));
    await tester.pumpAndSettle();

    final query = requestedUris.last.queryParameters;
    expect(query['from'], isNotNull);
    expect(query['to'], query['from']);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('history detail shows historical map and rating', (tester) async {
    await mount(
      tester,
      CitizenHistoryDetailPage(
        programmingId: 15,
        createController: (id) => deps.createHistoryController(id)!,
        showTiles: false,
      ),
    );

    expect(find.byType(HistoryMap), findsOneWidget);
    expect(find.text('5/5 · Calificado'), findsOneWidget);

    expect(find.byKey(const ValueKey('history-open-rating')), findsNothing);

    await tester.pump(const Duration(seconds: 45));

    expect(requests, 1);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('inactive history does not animate or request until activated', (
    tester,
  ) async {
    await deps.auth.restoreSession();

    final active = ValueNotifier<bool>(false);

    addTearDown(active.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: active,
            builder: (context, value, _) {
              return CitizenHistoryPage(
                createController: (id) => deps.createHistoryController(id)!,
                active: value,
              );
            },
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(requests, 0);

    expect(find.byType(CircularProgressIndicator), findsNothing);

    active.value = true;

    await tester.pumpAndSettle();

    expect(requests, 1);

    expect(find.text('5/5 · Calificado'), findsOneWidget);

    active.value = false;

    await tester.pumpAndSettle();

    expect(requests, 1);

    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
