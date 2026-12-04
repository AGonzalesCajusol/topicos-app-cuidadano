import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/navigation/app_routes.dart';
import 'package:topicos_ciudadano/core/network/api_client.dart';
import 'package:topicos_ciudadano/features/programming/data/repositories/programming_repository.dart';
import 'package:topicos_ciudadano/features/zone/presentation/widgets/zone_map.dart';
import 'package:topicos_ciudadano/features/history/presentation/widgets/history_map.dart';
import 'package:topicos_ciudadano/main.dart';

import '../../support/test_dependencies.dart';

import 'programming_detail_test.dart' show detailResponse;
import 'programming_integration_test.dart'
    show ProgrammingScenario, ProgrammingProfileRepository;

Map<String, dynamic> completedHistoryResponse({
  int id = 11,
  int zoneId = 1,
}) {
  final data = Map<String, dynamic>.from(
    detailResponse(id: id, zoneId: zoneId)['data'] as Map,
  );

  data['status'] = 'Finalizado';
  data['route_started'] = true;
  data['route_finished'] = true;
  data['started_at'] = '2026-12-01T09:00:00-05:00';
  data['finished_at'] = '2026-12-01T10:00:00-05:00';
  data['rating'] = null;
  data['already_rated'] = false;
  data['can_rate'] = true;

  final route = [
    {
      'id': 1,
      'latitude': -6.7480,
      'longitude': -79.8420,
      'accuracy': 8.5,
      'recorded_at': '2026-12-01T09:05:00-05:00',
    },
    {
      'id': 2,
      'latitude': -6.7465,
      'longitude': -79.8405,
      'accuracy': 7.0,
      'recorded_at': '2026-12-01T09:15:00-05:00',
    },
  ];

  data['route'] = route;
  data['point_count'] = route.length;
  data['route_total'] = route.length;
  data['route_pagination'] = {
    'current_page': 1,
    'last_page': 1,
    'per_page': 500,
    'total': route.length,
    'has_more_pages': false,
  };

  return {
    'success': true,
    'timezone': 'America/Lima',
    'data': data,
  };
}

class DetailWidgetScenario extends ProgrammingScenario {
  bool failDetail = false;
  bool includePerimeter = true;
  bool finishDetail = false;

  final detailIds = <int>[];
  final historyIds = <int>[];

  @override
  Future<http.Response> handle(http.Request request) async {
    final historyMatch = RegExp(r'/historial/([0-9]+)')
        .firstMatch(request.url.path);

    if (historyMatch != null) {
      final id = int.parse(historyMatch.group(1)!);
      historyIds.add(id);

      return http.Response(
        jsonEncode(completedHistoryResponse(id: id, zoneId: zoneId)),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    final match = RegExp(r'/programaciones/([0-9]+)')
        .firstMatch(request.url.path);

    if (match == null) {
      return super.handle(request);
    }

    expect(request.method, 'GET');
    expect(request.headers['authorization'], 'Bearer test-token');

    final id = int.parse(match.group(1)!);
    detailIds.add(id);

    final json = failDetail
        ? {
            'success': false,
            'message': 'No se encontró la programación.',
            'code': 'programming_not_found',
          }
        : finishDetail
        ? completedHistoryResponse(id: id, zoneId: zoneId)
        : detailResponse(
            id: id,
            zoneId: zoneId,
            includePerimeter: includePerimeter,
          );

    return http.Response(
      jsonEncode(json),
      failDetail ? 404 : 200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

void main() {
  late DetailWidgetScenario scenario;
  late ApiClient api;
  late AppDependencies deps;

  setUp(() {
    scenario = DetailWidgetScenario();

    api = ApiClient(
      baseUri: Uri.parse('https://example.com/api/v1/ciudadano'),
      client: MockClient(scenario.handle),
    );

    deps = AppDependencies.injected(
      repository: ProgrammingProfileRepository(scenario),
      storage: TestTokenStorage(token: 'test-token'),
      programmingRepository: LaravelProgrammingRepository(api),
    );
  });

  tearDown(() {
    api.close();
  });

  Future<void> openApp(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 950));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: () => deps),
    );

    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String label) async {
    final finder = find.text(label);

    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapActivityTab(WidgetTester tester) async {
    final tab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Historial'),
    );

    await tester.tap(tab);
    await tester.pumpAndSettle();
  }


  testWidgets('home opens detail with selected programming id', (tester) async {
    await openApp(tester);

    await tapText(tester, 'Ver detalle');

    expect(scenario.detailIds, [11]);

    expect(find.text('Detalle del servicio'), findsOneWidget);

    expect(find.text('Conductor de prueba'), findsOneWidget);

    expect(find.text('Ayudante de prueba 1'), findsOneWidget);

    expect(find.text('Ayudante de prueba 2'), findsOneWidget);

    expect(find.byType(ZoneMap), findsOneWidget);

    final map = tester.widget<ZoneMap>(find.byType(ZoneMap));

    expect(map.perimeter.length, 5);
    expect(map.showTiles, isFalse);
    expect(find.byTooltip('Acercar'), findsOneWidget);
    expect(find.byTooltip('Alejar'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Servicios de hoy'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('finished service detail shows the actual GPS route', (
    tester,
  ) async {
    scenario.finishDetail = true;

    await openApp(tester);
    await tapText(tester, 'Ver detalle');

    expect(find.text('Recorrido GPS realizado por el camión'), findsOneWidget);
    expect(find.byType(HistoryMap), findsOneWidget);
    expect(find.byType(ZoneMap), findsNothing);
    expect(find.text('2 puntos GPS registrados'), findsOneWidget);
    expect(find.byTooltip('Centrar recorrido'), findsOneWidget);
    expect(scenario.historyIds, [11]);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('calendar opens correct service and preserves selected date', (
    tester,
  ) async {
    await openApp(tester);

    await tapActivityTab(tester);
    await tapText(tester, 'Programaciones');

    final next = find.byTooltip('Mes siguiente');

    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();

    final date = find.byKey(const ValueKey('calendar-2026-12-02'));

    await tester.ensureVisible(date);
    await tester.tap(date);
    await tester.pumpAndSettle();

    await tapText(tester, 'Ver detalle');

    expect(scenario.detailIds, [13]);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Diciembre 2026'), findsOneWidget);

    expect(find.text('Miércoles, 2 de diciembre'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('citizen can open tomorrow service across month boundary', (
    tester,
  ) async {
    await openApp(tester);
    await tapActivityTab(tester);
    await tapText(tester, 'Programaciones');
    await tapText(tester, 'Mañana');

    expect(find.text('Programación de mañana'), findsOneWidget);
    expect(find.text('Martes, 1 de diciembre, 2026'), findsOneWidget);

    await tapText(tester, 'Ver detalle');

    expect(scenario.detailIds, [12]);
    expect(find.text('Detalle del servicio'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail shows information even without perimeter', (
    tester,
  ) async {
    scenario.includePerimeter = false;

    await openApp(tester);
    await tapText(tester, 'Ver detalle');

    expect(find.text('Conductor de prueba'), findsOneWidget);

    expect(find.text('No hay un perímetro disponible.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail supports retry after not found', (tester) async {
    scenario.failDetail = true;

    await openApp(tester);
    await tapText(tester, 'Ver detalle');

    expect(find.text('No pudimos cargar el servicio'), findsOneWidget);

    scenario.failDetail = false;

    await tapText(tester, 'Reintentar');

    expect(find.text('Conductor de prueba'), findsOneWidget);

    expect(scenario.detailIds, [11, 11]);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail clears data after zone change', (tester) async {
    await openApp(tester);
    await tapText(tester, 'Ver detalle');

    expect(find.text('Conductor de prueba'), findsOneWidget);

    scenario.zoneId = 2;

    await deps.auth.runAuthenticated<int>(
      (_) async => 2,
      zoneIdFromResult: (result) => result,
    );

    await tester.pumpAndSettle();

    expect(find.text('Conductor de prueba'), findsNothing);

    expect(find.text('Servicio no disponible'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail rejects missing programming id', (tester) async {
    await openApp(tester);

    final context = tester.element(find.text('Servicios de hoy'));

    Navigator.of(context).pushNamed(AppRoutes.programmingDetail);

    await tester.pumpAndSettle();

    expect(find.text('Programación no válida.'), findsOneWidget);

    expect(scenario.detailIds, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
)
        .firstMatch(request.url.path);

    if (historyMatch != null) {
      final id = int.parse(historyMatch.group(1)!);
      historyIds.add(id);

      return http.Response(
        jsonEncode(completedHistoryResponse(id: id, zoneId: zoneId)),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    final match = RegExp(r'/programaciones/(\d+)

    expect(request.method, 'GET');

    expect(request.headers['authorization'], 'Bearer test-token');

    final id = int.parse(match.group(1)!);

    detailIds.add(id);

    final json = failDetail
        ? {
            'success': false,
            'message': 'No se encontró la programación.',
            'code': 'programming_not_found',
          }
        : detailResponse(
            id: id,
            zoneId: zoneId,
            includePerimeter: includePerimeter,
          );

    return http.Response(
      jsonEncode(json),
      failDetail ? 404 : 200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

void main() {
  late DetailWidgetScenario scenario;
  late ApiClient api;
  late AppDependencies deps;

  setUp(() {
    scenario = DetailWidgetScenario();

    api = ApiClient(
      baseUri: Uri.parse('https://example.com/api/v1/ciudadano'),
      client: MockClient(scenario.handle),
    );

    deps = AppDependencies.injected(
      repository: ProgrammingProfileRepository(scenario),
      storage: TestTokenStorage(token: 'test-token'),
      programmingRepository: LaravelProgrammingRepository(api),
    );
  });

  tearDown(() {
    api.close();
  });

  Future<void> openApp(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 950));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: () => deps),
    );

    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String label) async {
    final finder = find.text(label);

    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapActivityTab(WidgetTester tester) async {
    final tab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Actividad'),
    );

    await tester.tap(tab);
    await tester.pumpAndSettle();
  }


  testWidgets('home opens detail with selected programming id', (tester) async {
    await openApp(tester);

    await tapText(tester, 'Ver detalle');

    expect(scenario.detailIds, [11]);

    expect(find.text('Detalle del servicio'), findsOneWidget);

    expect(find.text('Conductor de prueba'), findsOneWidget);

    expect(find.text('Ayudante de prueba 1'), findsOneWidget);

    expect(find.text('Ayudante de prueba 2'), findsOneWidget);

    expect(find.byType(ZoneMap), findsOneWidget);

    final map = tester.widget<ZoneMap>(find.byType(ZoneMap));

    expect(map.perimeter.length, 5);
    expect(map.showTiles, isFalse);
    expect(find.byTooltip('Acercar'), findsOneWidget);
    expect(find.byTooltip('Alejar'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Servicios de hoy'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('calendar opens correct service and preserves selected date', (
    tester,
  ) async {
    await openApp(tester);

    await tapActivityTab(tester);
    await tapText(tester, 'Programaciones');

    final next = find.byTooltip('Mes siguiente');

    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();

    final date = find.byKey(const ValueKey('calendar-2026-12-02'));

    await tester.ensureVisible(date);
    await tester.tap(date);
    await tester.pumpAndSettle();

    await tapText(tester, 'Ver detalle');

    expect(scenario.detailIds, [13]);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Diciembre 2026'), findsOneWidget);

    expect(find.text('Miércoles, 2 de diciembre'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('citizen can open tomorrow service across month boundary', (
    tester,
  ) async {
    await openApp(tester);
    await tapActivityTab(tester);
    await tapText(tester, 'Programaciones');
    await tapText(tester, 'Mañana');

    expect(find.text('Programación de mañana'), findsOneWidget);
    expect(find.text('Martes, 1 de diciembre, 2026'), findsOneWidget);

    await tapText(tester, 'Ver detalle');

    expect(scenario.detailIds, [12]);
    expect(find.text('Detalle del servicio'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail shows information even without perimeter', (
    tester,
  ) async {
    scenario.includePerimeter = false;

    await openApp(tester);
    await tapText(tester, 'Ver detalle');

    expect(find.text('Conductor de prueba'), findsOneWidget);

    expect(find.text('No hay un perímetro disponible.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail supports retry after not found', (tester) async {
    scenario.failDetail = true;

    await openApp(tester);
    await tapText(tester, 'Ver detalle');

    expect(find.text('No pudimos cargar el servicio'), findsOneWidget);

    scenario.failDetail = false;

    await tapText(tester, 'Reintentar');

    expect(find.text('Conductor de prueba'), findsOneWidget);

    expect(scenario.detailIds, [11, 11]);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail clears data after zone change', (tester) async {
    await openApp(tester);
    await tapText(tester, 'Ver detalle');

    expect(find.text('Conductor de prueba'), findsOneWidget);

    scenario.zoneId = 2;

    await deps.auth.runAuthenticated<int>(
      (_) async => 2,
      zoneIdFromResult: (result) => result,
    );

    await tester.pumpAndSettle();

    expect(find.text('Conductor de prueba'), findsNothing);

    expect(find.text('Servicio no disponible'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail rejects missing programming id', (tester) async {
    await openApp(tester);

    final context = tester.element(find.text('Servicios de hoy'));

    Navigator.of(context).pushNamed(AppRoutes.programmingDetail);

    await tester.pumpAndSettle();

    expect(find.text('Programación no válida.'), findsOneWidget);

    expect(scenario.detailIds, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
)
        .firstMatch(request.url.path);

    if (match == null) {
      return super.handle(request);
    }

    expect(request.method, 'GET');

    expect(request.headers['authorization'], 'Bearer test-token');

    final id = int.parse(match.group(1)!);

    detailIds.add(id);

    final json = failDetail
        ? {
            'success': false,
            'message': 'No se encontró la programación.',
            'code': 'programming_not_found',
          }
        : detailResponse(
            id: id,
            zoneId: zoneId,
            includePerimeter: includePerimeter,
          );

    return http.Response(
      jsonEncode(json),
      failDetail ? 404 : 200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

void main() {
  late DetailWidgetScenario scenario;
  late ApiClient api;
  late AppDependencies deps;

  setUp(() {
    scenario = DetailWidgetScenario();

    api = ApiClient(
      baseUri: Uri.parse('https://example.com/api/v1/ciudadano'),
      client: MockClient(scenario.handle),
    );

    deps = AppDependencies.injected(
      repository: ProgrammingProfileRepository(scenario),
      storage: TestTokenStorage(token: 'test-token'),
      programmingRepository: LaravelProgrammingRepository(api),
    );
  });

  tearDown(() {
    api.close();
  });

  Future<void> openApp(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 950));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: () => deps),
    );

    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String label) async {
    final finder = find.text(label);

    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapActivityTab(WidgetTester tester) async {
    final tab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Actividad'),
    );

    await tester.tap(tab);
    await tester.pumpAndSettle();
  }


  testWidgets('home opens detail with selected programming id', (tester) async {
    await openApp(tester);

    await tapText(tester, 'Ver detalle');

    expect(scenario.detailIds, [11]);

    expect(find.text('Detalle del servicio'), findsOneWidget);

    expect(find.text('Conductor de prueba'), findsOneWidget);

    expect(find.text('Ayudante de prueba 1'), findsOneWidget);

    expect(find.text('Ayudante de prueba 2'), findsOneWidget);

    expect(find.byType(ZoneMap), findsOneWidget);

    final map = tester.widget<ZoneMap>(find.byType(ZoneMap));

    expect(map.perimeter.length, 5);
    expect(map.showTiles, isFalse);
    expect(find.byTooltip('Acercar'), findsOneWidget);
    expect(find.byTooltip('Alejar'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Servicios de hoy'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('calendar opens correct service and preserves selected date', (
    tester,
  ) async {
    await openApp(tester);

    await tapActivityTab(tester);
    await tapText(tester, 'Programaciones');

    final next = find.byTooltip('Mes siguiente');

    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();

    final date = find.byKey(const ValueKey('calendar-2026-12-02'));

    await tester.ensureVisible(date);
    await tester.tap(date);
    await tester.pumpAndSettle();

    await tapText(tester, 'Ver detalle');

    expect(scenario.detailIds, [13]);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Diciembre 2026'), findsOneWidget);

    expect(find.text('Miércoles, 2 de diciembre'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('citizen can open tomorrow service across month boundary', (
    tester,
  ) async {
    await openApp(tester);
    await tapActivityTab(tester);
    await tapText(tester, 'Programaciones');
    await tapText(tester, 'Mañana');

    expect(find.text('Programación de mañana'), findsOneWidget);
    expect(find.text('Martes, 1 de diciembre, 2026'), findsOneWidget);

    await tapText(tester, 'Ver detalle');

    expect(scenario.detailIds, [12]);
    expect(find.text('Detalle del servicio'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail shows information even without perimeter', (
    tester,
  ) async {
    scenario.includePerimeter = false;

    await openApp(tester);
    await tapText(tester, 'Ver detalle');

    expect(find.text('Conductor de prueba'), findsOneWidget);

    expect(find.text('No hay un perímetro disponible.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail supports retry after not found', (tester) async {
    scenario.failDetail = true;

    await openApp(tester);
    await tapText(tester, 'Ver detalle');

    expect(find.text('No pudimos cargar el servicio'), findsOneWidget);

    scenario.failDetail = false;

    await tapText(tester, 'Reintentar');

    expect(find.text('Conductor de prueba'), findsOneWidget);

    expect(scenario.detailIds, [11, 11]);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail clears data after zone change', (tester) async {
    await openApp(tester);
    await tapText(tester, 'Ver detalle');

    expect(find.text('Conductor de prueba'), findsOneWidget);

    scenario.zoneId = 2;

    await deps.auth.runAuthenticated<int>(
      (_) async => 2,
      zoneIdFromResult: (result) => result,
    );

    await tester.pumpAndSettle();

    expect(find.text('Conductor de prueba'), findsNothing);

    expect(find.text('Servicio no disponible'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail rejects missing programming id', (tester) async {
    await openApp(tester);

    final context = tester.element(find.text('Servicios de hoy'));

    Navigator.of(context).pushNamed(AppRoutes.programmingDetail);

    await tester.pumpAndSettle();

    expect(find.text('Programación no válida.'), findsOneWidget);

    expect(scenario.detailIds, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
