import 'package:go_router/go_router.dart';

import '../core/auth/citizen_session_manager.dart';
import '../core/config/api_config.dart';
import '../core/network/citizen_api_client.dart';
import '../core/storage/citizen_storage.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/auth/presentation/profile_page.dart';
import '../features/auth/presentation/register_page.dart';
import '../features/auth/repositories/citizen_auth_repository.dart';
import '../features/auth/services/citizen_auth_service.dart';
import '../core/location/citizen_location_service.dart';
import '../features/zone/presentation/zone_page.dart';
import '../features/zone/providers/citizen_zone_provider.dart';
import '../features/zone/repositories/citizen_zone_repository.dart';
import '../features/programming/presentation/programming_detail_page.dart';
import '../features/programming/presentation/programming_list_page.dart';
import '../features/programming/providers/citizen_programming_provider.dart';
import '../features/programming/repositories/citizen_programming_repository.dart';
import '../features/tracking/presentation/tracking_page.dart';
import '../features/tracking/providers/citizen_tracking_provider.dart';
import '../features/tracking/repositories/citizen_tracking_repository.dart';
import '../features/history/presentation/history_detail_page.dart';
import '../features/history/presentation/history_list_page.dart';
import '../features/history/providers/citizen_history_provider.dart';
import '../features/history/repositories/citizen_history_repository.dart';
import '../features/ratings/presentation/rating_detail_page.dart';
import '../features/ratings/presentation/rating_form_page.dart';
import '../features/ratings/presentation/rating_list_page.dart';
import '../features/ratings/providers/citizen_rating_provider.dart';
import '../features/ratings/repositories/citizen_rating_repository.dart';
import 'auth_gate.dart';

final _citizenStorage = CitizenStorage();
final _sessionManager = CitizenSessionManager(storage: _citizenStorage);
CitizenApiClient _citizenApiClient() => CitizenApiClient(config: ApiConfig.current, storage: _citizenStorage, onUnauthorized: _sessionManager.invalidate);
final _authService = CitizenAuthService(
  CitizenAuthRepositoryImpl(
    apiClient: _citizenApiClient(),
    storage: _citizenStorage,
    sessionManager: _sessionManager,
  ),
);
final _zoneProvider = CitizenZoneProvider(
  repository: CitizenZoneRepositoryImpl(_citizenApiClient()),
  locationService: CitizenLocationService(),
);
final _programmingRepository = CitizenProgrammingRepositoryImpl(_citizenApiClient());
final _programmingProvider = CitizenProgrammingProvider(repository: _programmingRepository);
final _trackingRepository = CitizenTrackingRepositoryImpl(_citizenApiClient());
final _historyRepository = CitizenHistoryRepositoryImpl(_citizenApiClient());
final _historyProvider = CitizenHistoryProvider(repository: _historyRepository);
final _ratingRepository = CitizenRatingRepositoryImpl(_citizenApiClient());
final _ratingProvider = CitizenRatingProvider(repository: _ratingRepository);

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  refreshListenable: _sessionManager,
  redirect: (context, state) {
    if (_sessionManager.sessionExpired && !state.matchedLocation.startsWith('/auth/')) return '/auth/login';
    return null;
  },
  routes: <RouteBase>[
    GoRoute(path: '/', builder: (context, state) => AuthGate(authService: _authService)),
    GoRoute(path: '/auth/login', builder: (context, state) => LoginPage(authService: _authService)),
    GoRoute(path: '/auth/register', builder: (context, state) => RegisterPage(authService: _authService)),
    GoRoute(path: '/profile', builder: (context, state) => ProfilePage(authService: _authService)),
    GoRoute(path: '/zone', builder: (context, state) => ZonePage(provider: _zoneProvider)),
    GoRoute(path: '/programming', builder: (context, state) => ProgrammingListPage(provider: _programmingProvider)),
    GoRoute(path: '/programming/:id', builder: (context, state) => ProgrammingDetailPage(id: int.parse(state.pathParameters['id']!), repository: _programmingRepository)),
    GoRoute(path: '/programming/:id/tracking', builder: (context, state) => TrackingPage(programmingId: int.parse(state.pathParameters['id']!), provider: CitizenTrackingProvider(repository: _trackingRepository, sessionManager: _sessionManager))),
    GoRoute(path: '/history', builder: (context, state) => HistoryListPage(provider: _historyProvider)),
    GoRoute(path: '/history/:id', builder: (context, state) => HistoryDetailPage(id: int.parse(state.pathParameters['id']!), repository: _historyRepository)),
    GoRoute(path: '/ratings', builder: (context, state) => RatingListPage(provider: _ratingProvider)),
    GoRoute(path: '/ratings/new/:programmingId', builder: (context, state) => RatingFormPage(programmingId: int.parse(state.pathParameters['programmingId']!), provider: _ratingProvider)),
    GoRoute(path: '/ratings/:id', builder: (context, state) => RatingDetailPage(id: int.parse(state.pathParameters['id']!), repository: _ratingRepository)),
  ],
);
