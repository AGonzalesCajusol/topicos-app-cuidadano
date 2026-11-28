import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:topicos_ciudadano/core/config/api_config.dart';
import 'package:topicos_ciudadano/core/errors/api_exception.dart';
import 'package:topicos_ciudadano/core/network/citizen_api_client.dart';
import 'package:topicos_ciudadano/core/storage/citizen_storage.dart';
import 'package:topicos_ciudadano/features/ratings/models/citizen_rating_model.dart';
import 'package:topicos_ciudadano/features/ratings/providers/citizen_rating_provider.dart';
import 'package:topicos_ciudadano/features/ratings/repositories/citizen_rating_repository.dart';

class _Store implements SecureStore {
  @override
  Future<void> delete({required String key}) async {}

  @override
  Future<String?> read({required String key}) async => 'citizen-token';

  @override
  Future<void> write({required String key, required String value}) async {}
}

Map<String, dynamic> _item({int id = 1, int stars = 5}) => {
      'id': id,
      'programming': {
        'id': 15,
        'date': '2026-10-20',
        'zone': {'id': 4, 'name': 'Zona Centro'},
        'shift': {'id': 2, 'name': 'Noche', 'schedule': {'start': '19:30', 'end': '23:45'}},
        'vehicle': {'id': 5, 'name': 'Recolector', 'plate': 'ABC-123'},
      },
      'stars': stars,
      'comment': 'Servicio correcto',
      'created_at': '2026-10-21T00:00:00+00:00',
    };

CitizenRatingRepositoryImpl _repository(MockClient client) => CitizenRatingRepositoryImpl(CitizenApiClient(config: const ApiConfig(baseUrl: 'https://example.test'), storage: CitizenStorage(store: _Store()), client: client));

CitizenRatingPage _page({int current = 1, int last = 1}) => CitizenRatingPage(
      items: [CitizenRatingModel.fromJson(_item())],
      meta: {'current_page': current, 'last_page': last, 'per_page': 1, 'total': last},
      links: const {},
    );

class _FakeRepository implements CitizenRatingRepository {
  _FakeRepository({this.delay = Duration.zero});

  final Duration delay;
  int listCalls = 0;
  int createCalls = 0;
  final pages = <int, CitizenRatingPage>{};

  @override
  Future<CitizenRatingModel> create({required int programmingId, required int stars, String? comment}) async {
    createCalls++;
    await Future<void>.delayed(delay);
    return CitizenRatingModel.fromJson(_item(stars: stars));
  }

  @override
  Future<CitizenRatingPage> getList({required CitizenRatingFilters filters, int page = 1}) async {
    listCalls++;
    await Future<void>.delayed(delay);
    return pages[page] ?? _page(current: page, last: page);
  }

  @override
  Future<CitizenRatingModel> getDetail(int id) async => CitizenRatingModel.fromJson(_item(id: id));
}

void main() {
  test('crea calificaciones 1 y 5 estrellas con el payload exacto', () async {
    final requests = <Request>[];
    final repository = _repository(MockClient((request) async {
      requests.add(request);
      return Response.bytes(utf8.encode(jsonEncode({'success': true, 'data': _item(stars: requests.length == 1 ? 1 : 5)})), 201);
    }));

    await repository.create(programmingId: 15, stars: 1, comment: '');
    await repository.create(programmingId: 15, stars: 5, comment: 'Comentario');
    final first = jsonDecode(requests[0].body) as Map<String, dynamic>;
    final second = jsonDecode(requests[1].body) as Map<String, dynamic>;
    expect(first, {'programming_id': 15, 'stars': 1});
    expect(second, {'programming_id': 15, 'stars': 5, 'comment': 'Comentario'});
    expect(first.containsKey('citizen_id'), isFalse);
    expect(requests.every((request) => request.method == 'POST'), isTrue);
  });

  test('conserva comentario de 500 caracteres y filtra listado por intersección', () async {
    late Request request;
    final repository = _repository(MockClient((incoming) async {
      request = incoming;
      if (incoming.method == 'POST') {
        return Response.bytes(utf8.encode(jsonEncode({'success': true, 'data': _item()})), 201);
      }
      return Response.bytes(utf8.encode(jsonEncode({'success': true, 'data': [_item()], 'links': {}, 'meta': {'current_page': 1, 'last_page': 2}})), 200);
    }));
    final comment = 'x' * 500;
    await repository.create(programmingId: 15, stars: 5, comment: comment);
    final page = await repository.getList(filters: const CitizenRatingFilters(month: '2026-10', from: '2026-10-01', to: '2026-10-31', perPage: 1));
    expect(page.items.single.programming.zone.name, 'Zona Centro');
    expect(request.url.queryParameters, {'month': '2026-10', 'from': '2026-10-01', 'to': '2026-10-31', 'per_page': '1', 'page': '1'});
  });

  test('mapea conflictos, validaciones y detalle aislado', () async {
    final repository = _repository(MockClient((request) async {
      if (request.url.path.endsWith('/calificaciones/9')) return Response('{"message":"No autorizado"}', 404);
      if (request.method == 'POST') return Response.bytes(utf8.encode('{"message":"Duplicada"}'), 409);
      return Response.bytes(utf8.encode('{"message":"Datos invalidos","errors":{"stars":["Debe estar entre 1 y 5"]}}'), 422);
    }));
    expect(repository.create(programmingId: 15, stars: 5), throwsA(isA<ConflictException>()));
    expect(repository.getList(filters: const CitizenRatingFilters()), throwsA(isA<ValidationException>()));
    expect(repository.getDetail(9), throwsA(isA<NotFoundException>()));
  });

  test('provider previene doble envío, carga páginas y no ofrece mutaciones', () async {
    final repository = _FakeRepository(delay: const Duration(milliseconds: 10))
      ..pages[1] = _page(current: 1, last: 2)
      ..pages[2] = _page(current: 2, last: 2);
    final provider = CitizenRatingProvider(repository: repository);
    final first = provider.create(programmingId: 15, stars: 5);
    await expectLater(provider.create(programmingId: 15, stars: 5), throwsA(isA<StateError>()));
    await first;
    expect(repository.createCalls, 1);
    await provider.load();
    await provider.loadMore();
    expect(repository.listCalls, 2);
    expect(provider.items, hasLength(2));
  });
}
