import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/network/api_client.dart';
import 'package:topicos_ciudadano/features/programming/data/repositories/programming_repository.dart';
import 'package:topicos_ciudadano/features/tracking/presentation/citizen_tracking_page.dart';
import 'package:topicos_ciudadano/features/tracking/presentation/widgets/tracking_map.dart';

import '../../support/test_dependencies.dart';

import '../programming/programming_integration_test.dart'
    show ProgrammingScenario, ProgrammingProfileRepository;

import 'tracking_test.dart' show trackingResponse;

void main() {
  late AppDependencies deps;
  late ApiClient api;

  late String state;
  late int requests;

  setUp(() {
    state = 'live';
    requests = 0;

    api = ApiClient(
      baseUri: Uri.parse('https://example.com/api/v1/ciudadano'),
      client: MockClient((request) async {
        requests++;

        expect(
          request.url.path,
          '/api/v1/ciudadano/programaciones/15/seguimiento',
        );

        return http.Response(
          jsonEncode(trackingResponse(state: state)),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    deps = AppDependencies.injected(
      repository: ProgrammingProfileRepository(ProgrammingScenario()),
      storage: TestTokenStorage(token: 'test-token'),
      programmingRepository: LaravelProgrammingRepository(api),
    );
  });

  tearDown(() {
    deps.dispose();
    api.close();
  });

  Future<void> openTracking(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 950));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await deps.auth.restoreSession();

    await tester.pumpWidget(
      MaterialApp(
        home: CitizenTrackingPage(
          programmingId: 15,
          createController: (id) => deps.createTrackingController(id)!,
          showTiles: false,
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  Future<void> closeTracking(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());

    await tester.pump();
  }

  testWidgets('tracking displays actual GPS map', (tester) async {
    await openTracking(tester);

    expect(find.text('Seguimiento'), findsOneWidget);
    expect(find.byType(TrackingMap), findsOneWidget);
    expect(requests, 1);

    final map = tester.widget<TrackingMap>(find.byType(TrackingMap));

    expect(map.tracking.latestLocation, isNotNull);
    expect(map.tracking.pointCount, 1);
    expect(find.byTooltip('Acercar'), findsOneWidget);
    expect(find.byTooltip('Alejar'), findsOneWidget);
    expect(find.byTooltip('Centrar recorrido'), findsOneWidget);

    await closeTracking(tester);
  });

  testWidgets('active tracking polls after 15 seconds', (tester) async {
    await openTracking(tester);

    expect(requests, 1);

    await tester.pump(const Duration(seconds: 14));

    expect(requests, 1);

    await tester.pump(const Duration(seconds: 1));

    await tester.pumpAndSettle();

    expect(requests, 2);

    await closeTracking(tester);
  });

  testWidgets('pending service does not poll automatically', (tester) async {
    state = 'pending';

    await openTracking(tester);

    expect(find.text('Servicio pendiente'), findsOneWidget);

    await tester.pump(const Duration(seconds: 45));

    expect(requests, 1);

    await closeTracking(tester);
  });

  testWidgets('polling stops after service finishes', (tester) async {
    await openTracking(tester);

    state = 'finished';

    await tester.pump(const Duration(seconds: 15));

    await tester.pumpAndSettle();

    expect(find.text('Servicio finalizado'), findsOneWidget);

    expect(requests, 2);

    await tester.pump(const Duration(seconds: 45));

    expect(requests, 2);

    await closeTracking(tester);
  });

  testWidgets('polling stops after page disposal', (tester) async {
    await openTracking(tester);

    expect(requests, 1);

    await closeTracking(tester);

    await tester.pump(const Duration(seconds: 45));

    expect(requests, 1);
  });

  testWidgets('stale location remains visible on map', (tester) async {
    state = 'stale';

    await openTracking(tester);

    expect(find.text('Última ubicación registrada'), findsOneWidget);

    final map = tester.widget<TrackingMap>(find.byType(TrackingMap));

    expect(map.tracking.isStale, isTrue);
    expect(map.tracking.latestLocation, isNotNull);

    await closeTracking(tester);
  });
}
