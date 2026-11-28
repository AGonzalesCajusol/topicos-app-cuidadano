import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:topicos_ciudadano/core/config/api_config.dart';
import 'package:topicos_ciudadano/core/errors/api_exception.dart';
import 'package:topicos_ciudadano/core/network/citizen_api_client.dart';
import 'package:topicos_ciudadano/core/storage/citizen_storage.dart';
import 'package:topicos_ciudadano/features/programming/models/citizen_programming_model.dart';
import 'package:topicos_ciudadano/features/programming/providers/citizen_programming_provider.dart';
import 'package:topicos_ciudadano/features/programming/repositories/citizen_programming_repository.dart';

class _Store implements SecureStore {
  @override
  Future<void> delete({required String key}) async {}

  @override
  Future<String?> read({required String key}) async => 'citizen-token';

  @override
  Future<void> write({required String key, required String value}) async {}
}

Map<String, dynamic> _item({int id = 1}) => {
      'id': id,
      'date': '2026-12-10',
      'zone': {'id': 3, 'name': 'Centro'},
      'shift': {'id': 2, 'name': 'Turno histórico', 'schedule': {'start': '19:30', 'end': '23:45'}},
      'status': 'reprogramado',
      'vehicle': {'id': 5, 'name': 'Vehículo histórico', 'code': 'V1234', 'plate': 'HIS-999'},
    };

CitizenProgrammingRepositoryImpl _repository(MockClient client) => CitizenProgrammingRepositoryImpl(
      CitizenApiClient(config: const ApiConfig(baseUrl: 'https://example.test'), storage: CitizenStorage(store: _Store()), client: client),
    );

CitizenProgrammingPage _page({List<CitizenProgrammingModel>? items, int current = 1, int last = 1}) => CitizenProgrammingPage(
      items: items ?? [CitizenProgrammingModel.fromJson(_item())],
      meta: {'current_page': current, 'last_page': last, 'per_page': 1, 'total': last},
      links: const {},
    );

class _FakeRepository implements CitizenProgrammingRepository {
  _FakeRepository({this.delay = Duration.zero});

  Duration delay;
  int listCalls = 0;
  final pages = <int, CitizenProgrammingPage>{};

  @override
  Future<CitizenProgrammingPage> getList({required CitizenProgrammingFilters filters, int page = 1}) async {
    listCalls++;
    await Future<void>.delayed(delay);
    return pages[page] ?? _page(current: page, last: page);
  }

  @override
  Future<CitizenProgrammingModel> getDetail(int id) async => CitizenProgrammingModel.fromJson(_item(id: id));
}

void main() {
  test('listado exitoso envía filtros combinados y respeta paginación', () async {
    late http.Request request;
    final repository = _repository(MockClient((incoming) async {
      request = incoming;
      return http.Response.bytes(utf8.encode(jsonEncode({'success': true, 'data': [_item()], 'links': {'next': 'next'}, 'meta': {'current_page': 2, 'last_page': 3, 'per_page': 1, 'total': 3}})), 200);
    }));

    final page = await repository.getList(filters: const CitizenProgrammingFilters(month: '2026-12', from: '2026-12-10', to: '2026-12-20', perPage: 1), page: 2);

    expect(request.url.path, '/api/v1/ciudadano/programaciones');
    expect(request.url.queryParameters, {'month': '2026-12', 'from': '2026-12-10', 'to': '2026-12-20', 'per_page': '1', 'page': '2'});
    expect(page.items.single.shift.schedule.start, '19:30');
    expect(page.hasNextPage, isTrue);
  });

  test('listado vacío conserva estado de colección', () async {
    final repository = _repository(MockClient((_) async => http.Response('{"success":true,"data":[],"links":{},"meta":{"current_page":1,"last_page":1}}', 200)));
    final page = await repository.getList(filters: const CitizenProgrammingFilters());
    expect(page.items, isEmpty);
  });

  test('detalle conserva snapshot histórico y 404 se propaga', () async {
    final repository = _repository(MockClient((request) async {
      if (request.url.path.endsWith('/7')) return http.Response.bytes(utf8.encode(jsonEncode({'success': true, 'data': _item(id: 7)})), 200);
      return http.Response('{"message":"No encontrado"}', 404);
    }));

    final detail = await repository.getDetail(7);
    expect(detail.shift.name, 'Turno histórico');
    expect(detail.shift.schedule.end, '23:45');
    expect(detail.vehicle.name, 'Vehículo histórico');
    expect(detail.vehicle.plate, 'HIS-999');
    expect(repository.getDetail(99), throwsA(isA<NotFoundException>()));
  });

  test('409 sin zona confirmada deja al provider en error', () async {
    final repository = _repository(MockClient((_) async => http.Response('{"message":"No tienes una zona confirmada."}', 409)));
    final provider = CitizenProgrammingProvider(repository: repository);

    await provider.load();

    expect(provider.status, CitizenProgrammingStatus.error);
    expect(provider.errorMessage, 'No tienes una zona confirmada.');
  });

  test('provider evita solicitudes duplicadas y carga página siguiente', () async {
    final repository = _FakeRepository(delay: const Duration(milliseconds: 10))..pages[1] = _page(current: 1, last: 2)..pages[2] = _page(current: 2, last: 2);
    final provider = CitizenProgrammingProvider(repository: repository);

    await Future.wait([provider.load(), provider.load()]);
    expect(repository.listCalls, 1);
    expect(provider.hasNextPage, isTrue);

    await provider.loadMore();
    expect(repository.listCalls, 2);
    expect(provider.items, hasLength(2));
  });

  test('applyFilters reemplaza resultados con intersección backend', () async {
    final repository = _FakeRepository()..pages[1] = _page();
    final provider = CitizenProgrammingProvider(repository: repository);

    await provider.applyFilters(const CitizenProgrammingFilters(month: '2026-12', from: '2026-12-10', to: '2026-12-20'));

    expect(provider.filters.month, '2026-12');
    expect(provider.filters.from, '2026-12-10');
    expect(provider.filters.to, '2026-12-20');
  });
}
