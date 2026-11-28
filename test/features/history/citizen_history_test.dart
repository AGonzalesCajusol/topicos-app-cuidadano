import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:topicos_ciudadano/core/config/api_config.dart';
import 'package:topicos_ciudadano/core/errors/api_exception.dart';
import 'package:topicos_ciudadano/core/network/citizen_api_client.dart';
import 'package:topicos_ciudadano/core/storage/citizen_storage.dart';
import 'package:topicos_ciudadano/features/history/models/citizen_history_model.dart';
import 'package:topicos_ciudadano/features/history/providers/citizen_history_provider.dart';
import 'package:topicos_ciudadano/features/history/repositories/citizen_history_repository.dart';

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
      'date': '2026-10-20',
      'zone': {'id': 4, 'name': 'Zona Anterior'},
      'shift': {'id': 2, 'name': 'Turno histórico', 'schedule': {'start': '19:30', 'end': '23:45'}},
      'vehicle': {'id': 5, 'name': 'Vehículo histórico', 'plate': 'HIS-999'},
      'status': 'Finalizado',
      'started_at': '2026-10-20T19:30:00+00:00',
      'finished_at': '2026-10-20T23:45:00+00:00',
    };

CitizenHistoryRepositoryImpl _repository(MockClient client) => CitizenHistoryRepositoryImpl(CitizenApiClient(config: const ApiConfig(baseUrl: 'https://example.test'), storage: CitizenStorage(store: _Store()), client: client));

CitizenHistoryPage _page({List<CitizenHistoryModel>? items, int current = 1, int last = 1}) => CitizenHistoryPage(
      items: items ?? [CitizenHistoryModel.fromJson(_item())],
      meta: {'current_page': current, 'last_page': last, 'per_page': 1, 'total': last},
      links: const {},
    );

class _FakeRepository implements CitizenHistoryRepository {
  _FakeRepository({this.delay = Duration.zero});

  Duration delay;
  int calls = 0;
  final pages = <int, CitizenHistoryPage>{};

  @override
  Future<CitizenHistoryPage> getList({required CitizenHistoryFilters filters, int page = 1}) async {
    calls++;
    await Future<void>.delayed(delay);
    return pages[page] ?? _page(current: page, last: page);
  }

  @override
  Future<CitizenHistoryModel> getDetail(int id) async => CitizenHistoryModel.fromJson(_item(id: id));
}

void main() {
  test('listado envía filtros combinados y zone_id histórico explícito', () async {
    late Request request;
    final repository = _repository(MockClient((incoming) async {
      request = incoming;
      return Response.bytes(utf8.encode(jsonEncode({'success': true, 'data': [_item()], 'links': {}, 'meta': {'current_page': 1, 'last_page': 1, 'per_page': 1, 'total': 1}})), 200);
    }));

    final page = await repository.getList(filters: const CitizenHistoryFilters(month: '2026-10', from: '2026-10-01', to: '2026-10-31', zoneId: 4, perPage: 1));

    expect(request.url.path, '/api/v1/ciudadano/historial');
    expect(request.url.queryParameters, {'month': '2026-10', 'from': '2026-10-01', 'to': '2026-10-31', 'zone_id': '4', 'per_page': '1', 'page': '1'});
    expect(page.items.single.zone.name, 'Zona Anterior');
  });

  test('sin zone_id no se inventa autorización histórica', () {
    expect(const CitizenHistoryFilters(month: '2026-10').toQuery(page: 1), isNot(contains('zone_id')));
  });

  test('historial vacío y paginación', () async {
    final empty = _repository(MockClient((_) async => Response('{"success":true,"data":[],"links":{},"meta":{"current_page":1,"last_page":1}}', 200)));
    expect((await empty.getList(filters: const CitizenHistoryFilters())).items, isEmpty);

    final repository = _FakeRepository()..pages[1] = _page(current: 1, last: 2)..pages[2] = _page(current: 2, last: 2);
    final provider = CitizenHistoryProvider(repository: repository);
    await provider.load();
    expect(provider.hasNextPage, isTrue);
    await provider.loadMore();
    expect(provider.items, hasLength(2));
  });

  test('detalle conserva snapshot histórico y maneja 404 y 422', () async {
    final repository = _repository(MockClient((request) async {
      if (request.url.path.endsWith('/8')) return Response.bytes(utf8.encode(jsonEncode({'success': true, 'data': _item(id: 8)})), 200);
      if (request.url.path.endsWith('/9')) return Response('{"message":"No encontrado"}', 404);
      return Response.bytes(utf8.encode('{"message":"Filtros invalidos","errors":{"to":["La fecha no puede ser futura."]}}'), 422);
    }));

    final detail = await repository.getDetail(8);
    expect(detail.shift.name, 'Turno histórico');
    expect(detail.shift.schedule.end, '23:45');
    expect(detail.vehicle.name, 'Vehículo histórico');
    expect(detail.vehicle.plate, 'HIS-999');
    expect(detail.startedAt, isNotNull);
    expect(detail.finishedAt, isNotNull);
    expect(repository.getDetail(9), throwsA(isA<NotFoundException>()));
    expect(repository.getList(filters: const CitizenHistoryFilters()), throwsA(isA<ValidationException>()));
  });

  test('provider evita solicitudes duplicadas y aplica filtros', () async {
    final repository = _FakeRepository(delay: const Duration(milliseconds: 10))..pages[1] = _page();
    final provider = CitizenHistoryProvider(repository: repository);

    await Future.wait([provider.load(), provider.load()]);
    expect(repository.calls, 1);
    await provider.applyFilters(const CitizenHistoryFilters(month: '2026-10', from: '2026-10-01', to: '2026-10-31'));
    expect(provider.filters.month, '2026-10');
    expect(repository.calls, 2);
  });
}
