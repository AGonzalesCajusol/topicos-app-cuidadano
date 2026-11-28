import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:topicos_ciudadano/core/config/api_config.dart';
import 'package:topicos_ciudadano/core/errors/api_exception.dart';
import 'package:topicos_ciudadano/core/network/citizen_api_client.dart';
import 'package:topicos_ciudadano/core/storage/citizen_storage.dart';
import 'package:topicos_ciudadano/features/tracking/models/citizen_tracking_model.dart';
import 'package:topicos_ciudadano/features/tracking/providers/citizen_tracking_provider.dart';
import 'package:topicos_ciudadano/features/tracking/repositories/citizen_tracking_repository.dart';

class _Store implements SecureStore {
  @override
  Future<void> delete({required String key}) async {}

  @override
  Future<String?> read({required String key}) async => 'citizen-token';

  @override
  Future<void> write({required String key, required String value}) async {}
}

Map<String, dynamic> _payload({Object? location, bool stale = false, bool lowAccuracy = false}) => {
      'success': true,
      'data': {
        'programming_id': 7,
        'vehicle': {'id': 2, 'name': 'Recolector', 'plate': 'ABC-123'},
        'location': location,
        'last_seen_at': location == null ? null : '2026-11-20T15:00:00+00:00',
        'age_seconds': location == null ? null : 121,
        'is_stale': location == null ? null : stale,
        'is_low_accuracy': location == null ? null : lowAccuracy,
        'route_started': true,
      },
    };

Map<String, dynamic> _location({Object? accuracy = 10}) => {'latitude': -12.05, 'longitude': -75.95, 'accuracy': accuracy, 'recorded_at': '2026-11-20T15:00:00+00:00'};

CitizenTrackingRepositoryImpl _repository(MockClient client) => CitizenTrackingRepositoryImpl(CitizenApiClient(config: const ApiConfig(baseUrl: 'https://example.test'), storage: CitizenStorage(store: _Store()), client: client));

class _FakeTimer implements TrackingTimer {
  bool cancelled = false;

  @override
  void cancel() => cancelled = true;
}

class _FakeClock implements TrackingClock {
  Duration? interval;
  void Function()? callback;
  final timer = _FakeTimer();

  @override
  TrackingTimer periodic(Duration value, void Function() next) {
    interval = value;
    callback = next;
    return timer;
  }

  void fire() {
    if (!timer.cancelled) callback?.call();
  }
}

class _FakeRepository implements CitizenTrackingRepository {
  _FakeRepository(this.value, {this.delay = Duration.zero});

  CitizenTrackingModel value;
  Duration delay;
  int calls = 0;
  int activeCalls = 0;
  int maxActiveCalls = 0;

  @override
  Future<CitizenTrackingModel> getLatest(int programmingId) async {
    calls++;
    activeCalls++;
    if (activeCalls > maxActiveCalls) maxActiveCalls = activeCalls;
    await Future<void>.delayed(delay);
    activeCalls--;
    return value;
  }
}

CitizenTrackingModel _model({CitizenTrackingLocation? location, bool? stale = false, bool? lowAccuracy = false}) => CitizenTrackingModel(
      programmingId: 7,
      vehicle: const CitizenTrackingVehicle(id: 2, name: 'Recolector', plate: 'ABC-123'),
      location: location,
      lastSeenAt: location == null ? null : DateTime.utc(2026, 11, 20, 15),
      ageSeconds: location == null ? null : 121,
      isStale: stale,
      isLowAccuracy: lowAccuracy,
      routeStarted: true,
    );

void main() {
  test('parsea ubicación válida, null y accuracy null sin inventar datos', () async {
    final responses = [
      _payload(location: _location(accuracy: 8.5)),
      _payload(location: null),
      _payload(location: _location(accuracy: null)),
    ];
    final repository = _repository(MockClient((_) async => Response.bytes(utf8.encode(jsonEncode(responses.removeAt(0))), 200)));

    final valid = await repository.getLatest(7);
    final empty = await repository.getLatest(7);
    final noAccuracy = await repository.getLatest(7);

    expect(valid.location?.latitude, -12.05);
    expect(empty.location, isNull);
    expect(empty.ageSeconds, isNull);
    expect(noAccuracy.location?.accuracy, isNull);
  });

  test('mapea 404 y 409 del backend', () async {
    final repository = _repository(MockClient((request) async => Response('{"message":"No disponible"}', request.url.path.endsWith('/1/ubicacion') ? 404 : 409)));
    expect(repository.getLatest(1), throwsA(isA<NotFoundException>()));
    expect(repository.getLatest(2), throwsA(isA<ConflictException>()));
  });

  test('provider muestra stale, baja precisión y conserva última ubicación ante red', () async {
    final fake = _FakeRepository(_model(location: const CitizenTrackingLocation(latitude: -12.05, longitude: -75.95, accuracy: 10, recordedAt: null), stale: true));
    final provider = CitizenTrackingProvider(repository: fake);
    await provider.refresh(7);
    expect(provider.status, CitizenTrackingStatus.stale);

    fake.value = _model(location: const CitizenTrackingLocation(latitude: -12.05, longitude: -75.95, accuracy: 51, recordedAt: null), stale: false, lowAccuracy: true);
    await provider.refresh(7);
    expect(provider.status, CitizenTrackingStatus.lowAccuracy);
    expect(provider.tracking?.location, isNotNull);
  });

  test('provider expone stale y baja precisión como indicadores independientes', () async {
    final fake = _FakeRepository(_model(location: const CitizenTrackingLocation(latitude: 1, longitude: 2, accuracy: 51, recordedAt: null), stale: true, lowAccuracy: true));
    final provider = CitizenTrackingProvider(repository: fake);
    await provider.refresh(7);
    expect(provider.isStale, isTrue);
    expect(provider.hasLowAccuracy, isTrue);

    fake.value = _model(location: const CitizenTrackingLocation(latitude: 1, longitude: 2, accuracy: null, recordedAt: null), stale: true, lowAccuracy: null);
    await provider.refresh(7);
    expect(provider.isStale, isTrue);
    expect(provider.hasLowAccuracy, isFalse);
  });

  test('provider representa location null y errores 404/409', () async {
    final fake = _FakeRepository(_model());
    final provider = CitizenTrackingProvider(repository: fake);
    await provider.refresh(7);
    expect(provider.status, CitizenTrackingStatus.noLocation);

    final clock = _FakeClock();
    final unavailable = CitizenTrackingProvider(repository: _ErrorRepository(const NotFoundException(message: 'No existe')), clock: clock);
    unavailable.start(7);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(unavailable.status, CitizenTrackingStatus.unavailable);
    expect(unavailable.isPolling, isFalse);
    expect(clock.timer.cancelled, isTrue);
  });

  test('conserva la última ubicación válida ante error de conexión', () async {
    final provider = CitizenTrackingProvider(repository: _ErrorRepository(const NetworkException(message: 'Sin conexión')));
    provider.tracking = _model(location: const CitizenTrackingLocation(latitude: 1, longitude: 2, accuracy: 5, recordedAt: null));

    await provider.refresh(7);

    expect(provider.status, CitizenTrackingStatus.error);
    expect(provider.tracking?.location?.latitude, 1);
    expect(provider.errorMessage, 'Sin conexión');
  });

  test('actualiza cada 15 segundos, evita simultáneas y detiene polling', () async {
    final clock = _FakeClock();
    final fake = _FakeRepository(_model(location: const CitizenTrackingLocation(latitude: 1, longitude: 2, accuracy: 5, recordedAt: null)), delay: const Duration(milliseconds: 20));
    final provider = CitizenTrackingProvider(repository: fake, clock: clock);
    provider.start(7);
    expect(clock.interval, const Duration(seconds: 15));
    expect(provider.isPolling, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    clock.fire();
    clock.fire();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(fake.maxActiveCalls, 1);
    expect(fake.calls, 2);

    provider.stop();
    expect(provider.isPolling, isFalse);
    expect(clock.timer.cancelled, isTrue);
    clock.fire();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(fake.calls, 2);
  });

  test('401 durante polling detiene inmediatamente las consultas', () async {
    final clock = _FakeClock();
    final provider = CitizenTrackingProvider(repository: _ErrorRepository(const UnauthorizedException(message: 'Sesion expirada')), clock: clock);
    provider.start(7);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(provider.isPolling, isFalse);
    expect(clock.timer.cancelled, isTrue);
  });
}

class _ErrorRepository implements CitizenTrackingRepository {
  const _ErrorRepository(this.error);

  final ApiException error;

  @override
  Future<CitizenTrackingModel> getLatest(int programmingId) => Future<CitizenTrackingModel>.error(error);
}
