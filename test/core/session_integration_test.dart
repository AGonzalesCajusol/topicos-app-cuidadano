import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:topicos_ciudadano/core/auth/citizen_session_manager.dart';
import 'package:topicos_ciudadano/core/storage/citizen_storage.dart';
import 'package:topicos_ciudadano/features/tracking/models/citizen_tracking_model.dart';
import 'package:topicos_ciudadano/features/tracking/providers/citizen_tracking_provider.dart';
import 'package:topicos_ciudadano/features/tracking/repositories/citizen_tracking_repository.dart';

class _Store implements SecureStore {
  final values = <String, String>{CitizenStorage.accessTokenKey: 'token', CitizenStorage.profileKey: '{}'};

  @override
  Future<void> delete({required String key}) async => values.remove(key);

  @override
  Future<String?> read({required String key}) async => values[key];

  @override
  Future<void> write({required String key, required String value}) async => values[key] = value;
}

class _Timer implements TrackingTimer {
  bool cancelled = false;

  @override
  void cancel() => cancelled = true;
}

class _Clock implements TrackingClock {
  final timer = _Timer();
  void Function()? callback;

  @override
  TrackingTimer periodic(Duration interval, void Function() next) {
    callback = next;
    return timer;
  }

  void fire() {
    if (!timer.cancelled) callback?.call();
  }
}

class _Repository implements CitizenTrackingRepository {
  int calls = 0;

  @override
  Future<CitizenTrackingModel> getLatest(int programmingId) async {
    calls++;
    return const CitizenTrackingModel(
      programmingId: 7,
      vehicle: CitizenTrackingVehicle(id: 1, name: 'Recolector', plate: 'ABC-123'),
      location: null,
      lastSeenAt: null,
      ageSeconds: null,
      isStale: null,
      isLowAccuracy: null,
      routeStarted: true,
    );
  }
}

void main() {
  testWidgets('expiración redirige una sola vez al login', (tester) async {
    final manager = CitizenSessionManager(storage: CitizenStorage(store: _Store()));
    var redirects = 0;
    final router = GoRouter(
      initialLocation: '/profile',
      refreshListenable: manager,
      redirect: (context, state) {
        if (manager.sessionExpired && state.matchedLocation != '/login') {
          redirects++;
          return '/login';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/profile', builder: (_, state) => const Text('profile')),
        GoRoute(path: '/login', builder: (_, state) => const Text('login')),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    expect(find.text('profile'), findsOneWidget);
    await manager.invalidate();
    await manager.invalidate();
    await tester.pumpAndSettle();
    expect(find.text('login'), findsOneWidget);
    expect(redirects, 1);
  });

  test('logout/invalidation stops tracking and no requests continue', () async {
    final manager = CitizenSessionManager(storage: CitizenStorage(store: _Store()));
    final clock = _Clock();
    final repository = _Repository();
    final provider = CitizenTrackingProvider(repository: repository, clock: clock, sessionManager: manager);
    provider.start(7);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final callsBeforeLogout = repository.calls;

    await manager.invalidate();
    clock.fire();
    await Future<void>.delayed(const Duration(milliseconds: 5));

    expect(provider.isPolling, isFalse);
    expect(clock.timer.cancelled, isTrue);
    expect(repository.calls, callsBeforeLogout);
    provider.dispose();
  });
}
