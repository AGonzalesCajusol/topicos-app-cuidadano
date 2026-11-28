import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:topicos_ciudadano/app/auth_gate.dart';
import 'package:topicos_ciudadano/core/theme/app_theme.dart';
import 'package:topicos_ciudadano/core/widgets/app_error_state.dart';
import 'package:topicos_ciudadano/features/auth/models/citizen_auth_model.dart';
import 'package:topicos_ciudadano/features/auth/models/citizen_profile_model.dart';
import 'package:topicos_ciudadano/features/auth/presentation/login_page.dart';
import 'package:topicos_ciudadano/features/auth/presentation/register_page.dart';
import 'package:topicos_ciudadano/features/auth/repositories/citizen_auth_repository.dart';
import 'package:topicos_ciudadano/features/auth/services/citizen_auth_service.dart';
import 'package:topicos_ciudadano/features/history/models/citizen_history_model.dart';
import 'package:topicos_ciudadano/features/history/presentation/history_list_page.dart';
import 'package:topicos_ciudadano/features/history/providers/citizen_history_provider.dart';
import 'package:topicos_ciudadano/features/history/repositories/citizen_history_repository.dart';
import 'package:topicos_ciudadano/features/ratings/models/citizen_rating_model.dart';
import 'package:topicos_ciudadano/features/ratings/presentation/rating_form_page.dart';
import 'package:topicos_ciudadano/features/ratings/presentation/rating_list_page.dart';
import 'package:topicos_ciudadano/features/ratings/providers/citizen_rating_provider.dart';
import 'package:topicos_ciudadano/features/ratings/repositories/citizen_rating_repository.dart';
import 'package:topicos_ciudadano/features/tracking/models/citizen_tracking_model.dart';
import 'package:topicos_ciudadano/features/tracking/presentation/tracking_page.dart';
import 'package:topicos_ciudadano/features/tracking/providers/citizen_tracking_provider.dart';
import 'package:topicos_ciudadano/features/tracking/repositories/citizen_tracking_repository.dart';

const _profile = CitizenProfileModel(id: 4, dni: '12345678', firstName: 'Ana', lastName: 'Perez', email: 'ana@example.test');

class _AuthRepository implements CitizenAuthRepository {
  _AuthRepository({this.session = false});

  bool session;

  @override
  Future<CitizenAuthModel> login({required String email, required String password}) async => const CitizenAuthModel(accessToken: 'token', tokenType: 'Bearer', citizen: _profile);

  @override
  Future<CitizenAuthModel> register({required String dni, required String firstName, required String lastName, required String email, required String password, required String passwordConfirmation}) async => const CitizenAuthModel(accessToken: 'token', tokenType: 'Bearer', citizen: _profile);

  @override
  Future<CitizenProfileModel> getProfile() async => _profile;

  @override
  Future<void> logout() async => session = false;

  @override
  Future<bool> hasSession() async => session;
}

Map<String, dynamic> _historyJson() => {
      'id': 8,
      'date': '2026-11-20',
      'zone': {'id': 1, 'name': 'Zona Centro'},
      'shift': {'id': 1, 'name': 'Manana', 'schedule': {'start': '08:00', 'end': '12:00'}},
      'vehicle': {'id': 1, 'name': 'Recolector', 'plate': 'ABC-123'},
      'status': 'Finalizado',
      'started_at': null,
      'finished_at': null,
    };

class _HistoryRepository implements CitizenHistoryRepository {
  @override
  Future<CitizenHistoryPage> getList({required CitizenHistoryFilters filters, int page = 1}) async => CitizenHistoryPage(items: [CitizenHistoryModel.fromJson(_historyJson())], meta: const {'current_page': 1, 'last_page': 1}, links: const {});

  @override
  Future<CitizenHistoryModel> getDetail(int id) async => CitizenHistoryModel.fromJson(_historyJson());
}

Map<String, dynamic> _ratingJson() => {
      'id': 1,
      'programming': {
        'id': 8,
        'date': '2026-11-20',
        'zone': {'id': 1, 'name': 'Zona Centro'},
        'shift': {'id': 1, 'name': 'Manana', 'schedule': {'start': '08:00', 'end': '12:00'}},
        'vehicle': {'id': 1, 'name': 'Recolector', 'plate': 'ABC-123'},
      },
      'stars': 5,
      'comment': 'Correcto',
      'created_at': '2026-11-21T00:00:00Z',
    };

class _RatingRepository implements CitizenRatingRepository {
  @override
  Future<CitizenRatingModel> create({required int programmingId, required int stars, String? comment}) async => CitizenRatingModel.fromJson(_ratingJson());

  @override
  Future<CitizenRatingPage> getList({required CitizenRatingFilters filters, int page = 1}) async => CitizenRatingPage(items: [CitizenRatingModel.fromJson(_ratingJson())], meta: const {'current_page': 1, 'last_page': 1}, links: const {});

  @override
  Future<CitizenRatingModel> getDetail(int id) async => CitizenRatingModel.fromJson(_ratingJson());
}

class _TrackingRepository implements CitizenTrackingRepository {
  @override
  Future<CitizenTrackingModel> getLatest(int programmingId) async => const CitizenTrackingModel(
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

Widget _app(Widget child) => MaterialApp(theme: AppTheme.light, home: child);

void main() {
  testWidgets('login y registro exponen sus formularios', (tester) async {
    final authService = CitizenAuthService(_AuthRepository());
    await tester.pumpWidget(_app(LoginPage(authService: authService)));
    expect(find.text('Bienvenido'), findsOneWidget);
    expect(find.text('Crear una cuenta'), findsOneWidget);
    await tester.pumpWidget(_app(RegisterPage(authService: authService)));
    expect(find.text('Crear cuenta'), findsOneWidget);
    expect(find.text('Registrarme'), findsOneWidget);
  });

  testWidgets('AuthGate restaura sesión y muestra perfil protegido', (tester) async {
    await tester.pumpWidget(_app(AuthGate(authService: CitizenAuthService(_AuthRepository(session: true)))));
    await tester.pumpAndSettle();
    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('Hola, Ana'), findsOneWidget);
  });

  testWidgets('detalle de historial muestra datos del servicio', (tester) async {
    final provider = CitizenHistoryProvider(repository: _HistoryRepository());
    await tester.pumpWidget(_app(HistoryListPage(provider: provider)));
    await tester.pumpAndSettle();
    expect(find.text('Zona Centro'), findsOneWidget);
    expect(find.text('Finalizado'), findsOneWidget);
  });

  testWidgets('tracking representa ausencia de ubicación sin marcador ficticio', (tester) async {
    final provider = CitizenTrackingProvider(repository: _TrackingRepository());
    await tester.pumpWidget(_app(TrackingPage(programmingId: 7, provider: provider)));
    await tester.pumpAndSettle();
    expect(find.byType(AppErrorState), findsOneWidget);
    expect(find.byIcon(Icons.directions_bus), findsNothing);
  });

  testWidgets('formulario y listado de calificaciones son accesibles', (tester) async {
    final provider = CitizenRatingProvider(repository: _RatingRepository());
    await tester.pumpWidget(_app(RatingFormPage(programmingId: 8, provider: provider)));
    expect(find.byIcon(Icons.star_border), findsNWidgets(5));
    expect(find.textContaining('/500'), findsOneWidget);
    await tester.pumpWidget(_app(RatingListPage(provider: provider)));
    await tester.pumpAndSettle();
    expect(find.text('Mis calificaciones'), findsWidgets);
    expect(find.text('Zona Centro'), findsOneWidget);
  });
}
