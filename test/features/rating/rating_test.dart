import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/network/api_client.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';
import 'package:topicos_ciudadano/features/programming/data/repositories/programming_repository.dart';
import 'package:topicos_ciudadano/features/rating/application/rating_controller.dart';
import 'package:topicos_ciudadano/features/rating/data/models/rating_models.dart';
import 'package:topicos_ciudadano/features/rating/presentation/citizen_rating_page.dart';

import '../../support/test_dependencies.dart';

import '../programming/programming_integration_test.dart'
    show ProgrammingScenario, ProgrammingProfileRepository;

import '../tracking/tracking_test.dart' show trackingResponse;

Map<String, dynamic> ratingResponse({
  int programmingId = 15,
  int zoneId = 1,
  bool finished = true,
  int? stars,
  String? comment,
}) {
  final source = trackingResponse(
    programmingId: programmingId,
    zoneId: zoneId,
    state: finished ? 'finished' : 'pending',
  );

  final data = Map<String, dynamic>.from(source['data'] as Map);

  return {
    'success': true,
    'timezone': 'America/Lima',
    'data': {
      ...data,
      'can_rate': finished && stars == null,
      'already_rated': stars != null,
      'rating': stars == null
          ? null
          : {
              'id': 1,
              'stars': stars,
              'comment': comment,
              'created_at': '2026-12-01T10:30:00-05:00',
            },
    },
  };
}

void main() {
  late ApiClient api;
  late LaravelProgrammingRepository repository;
  late AppDependencies deps;
  late TestTokenStorage storage;

  late int gets;
  late int posts;
  late int responseId;
  late int responseZone;
  late bool finished;
  late bool failPost;
  late int? savedStars;
  late String? savedComment;

  setUp(() {
    gets = 0;
    posts = 0;
    responseId = 15;
    responseZone = 1;
    finished = true;
    failPost = false;
    savedStars = null;
    savedComment = null;

    storage = TestTokenStorage(token: 'test-token');

    api = ApiClient(
      baseUri: Uri.parse('https://example.com/api/v1/ciudadano'),
      client: MockClient((request) async {
        expect(
          request.url.path,
          '/api/v1/ciudadano/programaciones/15/calificacion',
        );

        expect(request.headers['authorization'], 'Bearer test-token');

        if (request.method == 'GET') {
          gets++;
        } else {
          expect(request.method, 'POST');
          posts++;

          final body = jsonDecode(request.body) as Map;

          expect(body.containsKey('citizen_id'), isFalse);
          expect(body.containsKey('zone_id'), isFalse);

          savedStars = body['stars'] as int;
          savedComment = body['comment'] as String?;

          if (failPost) {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'Respuesta no disponible.',
              }),
              503,
              headers: {'content-type': 'application/json'},
            );
          }
        }

        return http.Response(
          jsonEncode(
            ratingResponse(
              programmingId: responseId,
              zoneId: responseZone,
              finished: finished,
              stars: savedStars,
              comment: savedComment,
            ),
          ),
          request.method == 'POST' ? 201 : 200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    repository = LaravelProgrammingRepository(api);

    deps = AppDependencies.injected(
      repository: ProgrammingProfileRepository(ProgrammingScenario()),
      storage: storage,
      programmingRepository: repository,
    );
  });

  tearDown(() {
    deps.dispose();
    api.close();
  });

  Future<RatingController> openController() async {
    await deps.auth.restoreSession();

    final controller = deps.createRatingController(15)!;

    addTearDown(controller.dispose);

    await controller.load();

    return controller;
  }

  test('finished service can be rated', () {
    final model = RatingModel.fromJson(ratingResponse());

    expect(model.canRate, isTrue);
    expect(model.alreadyRated, isFalse);
  });

  test('existing rating is read only', () {
    final model = RatingModel.fromJson(
      ratingResponse(stars: 5, comment: 'Excelente'),
    );

    expect(model.rating?.stars, 5);
    expect(model.rating?.comment, 'Excelente');
    expect(model.canRate, isFalse);
  });

  test('pending service cannot be rated', () {
    final model = RatingModel.fromJson(ratingResponse(finished: false));

    expect(model.canRate, isFalse);
  });

  test('model rejects invalid stars', () {
    expect(
      () => RatingModel.fromJson(ratingResponse(stars: 6)),
      throwsA(isA<ApiException>()),
    );
  });

  test('model rejects oversized comment', () {
    expect(
      () => RatingModel.fromJson(
        ratingResponse(stars: 5, comment: List.filled(501, 'a').join()),
      ),
      throwsA(isA<ApiException>()),
    );
  });

  test('model rejects inconsistent eligibility', () {
    final json = ratingResponse(stars: 5);

    (json['data'] as Map)['can_rate'] = true;

    expect(() => RatingModel.fromJson(json), throwsA(isA<ApiException>()));
  });

  test('repository rejects different programming id', () async {
    responseId = 99;

    await expectLater(
      repository.getRating(token: 'test-token', programmingId: 15),
      throwsA(isA<ApiException>()),
    );
  });

  test('controller submits one immutable rating', () async {
    final controller = await openController();

    expect(controller.canSubmit, isTrue);

    await controller.submit(stars: 5, comment: ' Excelente ');

    expect(controller.result?.rating?.stars, 5);
    expect(savedComment, 'Excelente');
    expect(controller.canSubmit, isFalse);

    await controller.submit(stars: 1);

    expect(posts, 1);
    expect(savedStars, 5);
  });

  test('controller blocks rating before completion', () async {
    finished = false;

    final controller = await openController();

    await controller.submit(stars: 5);

    expect(posts, 0);
    expect(controller.canSubmit, isFalse);
  });

  test('controller rejects another zone response', () async {
    responseZone = 2;

    final controller = await openController();

    expect(controller.result, isNull);
    expect(controller.error, isNotNull);
    expect(controller.canSubmit, isFalse);
  });

  test('controller clears rating after zone change', () async {
    final controller = await openController();

    await deps.auth.runAuthenticated<int>(
      (_) async => 2,
      zoneIdFromResult: (value) => value,
    );

    expect(controller.accessLost, isTrue);
    expect(controller.result, isNull);
    expect(controller.canSubmit, isFalse);
  });

  test('controller reconciles a lost submission response', () async {
    final controller = await openController();

    failPost = true;

    await controller.submit(stars: 4);

    expect(controller.error, isNotNull);
    expect(controller.canSubmit, isFalse);

    await controller.submit(stars: 2);

    expect(posts, 1);

    await controller.load();

    expect(controller.result?.rating?.stars, 4);
    expect(controller.canSubmit, isFalse);
    expect(gets, 2);
  });

  Future<void> openPage(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 950));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await deps.auth.restoreSession();

    await tester.pumpWidget(
      MaterialApp(
        home: CitizenRatingPage(
          programmingId: 15,
          createController: (id) => deps.createRatingController(id)!,
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('rating page submits after confirmation', (tester) async {
    await openPage(tester);

    final star = find.byKey(const ValueKey('rating-star-5'));

    await tester.ensureVisible(star);
    await tester.tap(star);
    await tester.pumpAndSettle();

    final comment = find.byKey(const ValueKey('rating-comment'));

    await tester.ensureVisible(comment);
    await tester.enterText(comment, 'Buen servicio');

    final submit = find.byKey(const ValueKey('submit-rating'));

    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(posts, 0);

    await tester.tap(find.byKey(const ValueKey('confirm-rating')));

    await tester.pumpAndSettle();

    expect(posts, 1);
    expect(savedStars, 5);
    expect(savedComment, 'Buen servicio');

    expect(find.text('Gracias por tu opinión'), findsOneWidget);

    expect(submit, findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('previously rated service has no edit form', (tester) async {
    savedStars = 4;
    savedComment = 'Servicio correcto';

    await openPage(tester);

    expect(find.text('Gracias por tu opinión'), findsOneWidget);
    expect(find.text('Servicio correcto'), findsOneWidget);

    expect(find.byKey(const ValueKey('submit-rating')), findsNothing);

    expect(posts, 0);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
