import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/widgets/app_button.dart';

import '../../features/welcome/presentation/welcome_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/zone/presentation/zone_page.dart';
import '../../features/zone/application/zone_controller.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/home/presentation/citizen_home_page.dart';
import '../../features/programming/application/programming_controller.dart';
import '../../features/programming/presentation/citizen_programming_page.dart';
import '../../features/programming/presentation/programming_list_page.dart';
import '../../features/programming/presentation/programming_detail_page.dart';
import '../../features/programming/presentation/citizen_programming_detail_page.dart';
import '../../features/programming/application/programming_detail_controller.dart';
import '../../features/tracking/presentation/tracking_page.dart';
import '../../features/tracking/presentation/citizen_tracking_page.dart';
import '../../features/tracking/application/tracking_controller.dart';
import '../../features/zone/data/services/citizen_location_service.dart';
import '../../features/rating/presentation/rating_page.dart';
import '../../features/rating/presentation/citizen_rating_page.dart';
import '../../features/rating/application/rating_controller.dart';
import '../../features/history/presentation/history_list_page.dart';
import '../../features/history/presentation/citizen_history_page.dart';
import '../../features/history/presentation/citizen_history_detail_page.dart';
import '../../features/history/application/history_controller.dart';
import '../../features/history/presentation/history_detail_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/auth/presentation/widgets/session_logout_button.dart';

import 'app_routes.dart';

export 'app_routes.dart';

abstract final class AppRouter {
  static Map<String, WidgetBuilder> get routes => buildRoutes();

  static Map<String, WidgetBuilder> buildRoutes({
    ZoneController Function()? createZoneController,
    bool showMapTiles = false,
    HistoryController Function(int?)? createHistoryController,
    RatingController Function(int)? createRatingController,
    TrackingController Function(int)? createTrackingController,
    CitizenLocationService? trackingLocationService,
    ProgrammingController Function()? createProgrammingController,
    ProgrammingDetailController Function(int)?
    createProgrammingDetailController,
  }) => {
    AppRoutes.welcome: (context) => WelcomePage(
      actions: [
        _action(context, label: 'Iniciar sesión', route: AppRoutes.login),
        _action(
          context,
          label: 'Crear cuenta',
          route: AppRoutes.register,
          outlined: true,
        ),
      ],
    ),

    AppRoutes.login: (context) => const LoginPage(),

    AppRoutes.register: (context) => const RegisterPage(),

    AppRoutes.zone: (context) => ZonePage(
      createController: createZoneController,
      showTiles: showMapTiles,
      actions: const [SessionLogoutButton()],
    ),

    AppRoutes.zoneManage: (context) => ZonePage(
      createController: createZoneController,
      allowBack: true,
      showTiles: showMapTiles,
    ),

    AppRoutes.main: (context) => MainNavigationPage(
      createHistoryController: createHistoryController,
      createProgrammingController: createProgrammingController,
    ),

    AppRoutes.programming: (context) => createProgrammingController != null
        ? CitizenProgrammingPage(
            createController: createProgrammingController,
            showUpcomingInitially:
                ModalRoute.of(context)?.settings.arguments != 'calendar',
          )
        : ProgrammingListPage(
            actions: [
              _action(
                context,
                label: 'Ver detalle de programación',
                route: AppRoutes.programmingDetail,
                icon: Icons.event_note,
              ),
            ],
          ),

    AppRoutes.history: (context) => createHistoryController != null
        ? Scaffold(
            appBar: AppBar(
              title: const Text('Recorridos realizados'),
            ),
            body: CitizenHistoryPage(
              createController: createHistoryController!,
              showTitle: false,
            ),
          )
        : HistoryListPage(
            actions: [
              _action(
                context,
                label: 'Ver detalle del recorrido',
                route: AppRoutes.historyDetail,
                icon: Icons.receipt_long_outlined,
              ),
            ],
          ),

    AppRoutes.programmingDetail: (context) {
      if (createProgrammingDetailController == null) {
        return ProgrammingDetailPage(
          actions: [
            _action(
              context,
              label: 'Ver seguimiento',
              route: AppRoutes.tracking,
              icon: Icons.map_outlined,
            ),
          ],
        );
      }

      final argument = ModalRoute.of(context)?.settings.arguments;

      if (argument is! int || argument <= 0) {
        return Scaffold(
          appBar: AppBar(title: const Text('Detalle del servicio')),
          body: const Center(child: Text('Programación no válida.')),
        );
      }

      return CitizenProgrammingDetailPage(
        programmingId: argument,
        createController: createProgrammingDetailController,
        createHistoryController: createHistoryController,
        showTiles: showMapTiles,
      );
    },

    AppRoutes.tracking: (context) {
      if (createTrackingController == null) {
        return const TrackingPage();
      }

      final argument = ModalRoute.of(context)?.settings.arguments;

      if (argument is! int || argument <= 0) {
        return Scaffold(
          appBar: AppBar(title: const Text('Seguimiento')),
          body: const Center(child: Text('Programación no válida.')),
        );
      }

      return CitizenTrackingPage(
        programmingId: argument,
        createController: createTrackingController,
        locationService: trackingLocationService,
        showTiles: showMapTiles,
      );
    },

    AppRoutes.historyDetail: (context) {
      if (createHistoryController != null) {
        final argument = ModalRoute.of(context)?.settings.arguments;

        if (argument is! int || argument <= 0) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detalle del recorrido')),
            body: const Center(child: Text('Programación no válida.')),
          );
        }

        return CitizenHistoryDetailPage(
          programmingId: argument,
          createController: createHistoryController,
          showTiles: showMapTiles,
        );
      }

      return HistoryDetailPage(
        actions: [
          _action(
            context,
            label: 'Calificar servicio',
            route: AppRoutes.rating,
            icon: Icons.star_outline,
          ),
        ],
      );
    },

    AppRoutes.rating: (context) {
      if (createRatingController == null) {
        return const RatingPage();
      }

      final argument = ModalRoute.of(context)?.settings.arguments;

      if (argument is! int || argument <= 0) {
        return Scaffold(
          appBar: AppBar(title: const Text('Calificar servicio')),
          body: const Center(child: Text('Programación no válida.')),
        );
      }

      return CitizenRatingPage(
        programmingId: argument,
        createController: createRatingController,
      );
    },
  };

  static Widget _action(
    BuildContext context, {
    required String label,
    required String route,
    IconData? icon,
    bool outlined = false,
  }) {
    return AppButton(
      label: label,
      icon: icon,
      isOutlined: outlined,
      onPressed: () {
        Navigator.of(context).pushNamed(route);
      },
    );
  }
}

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({
    super.key,
    this.createProgrammingController,
    this.createHistoryController,
  });

  final HistoryController Function(int?)? createHistoryController;

  final ProgrammingController Function()? createProgrammingController;

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _selectedIndex = 0;
  bool _exitDialogOpen = false;

  Future<void> _handleBack() async {
    if (_selectedIndex != 0) {
      setState(() => _selectedIndex = 0);
      return;
    }

    if (_exitDialogOpen) return;

    _exitDialogOpen = true;

    bool? shouldExit;

    try {
      shouldExit = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: Icon(
            Icons.logout_rounded,
            color: Theme.of(dialogContext).colorScheme.primary,
            size: 36,
          ),
          title: const Text('¿Salir de TOPICOS?'),
          content: const Text(
            '¿Deseas salir de la aplicación?',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            OutlinedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Salir'),
            ),
          ],
        ),
      );
    } finally {
      _exitDialogOpen = false;
    }

    if (shouldExit == true && mounted) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      widget.createProgrammingController != null
          ? CitizenHomePage(
              createController: widget.createProgrammingController!,
              active: _selectedIndex == 0,
            )
          : HomePage(
              actions: [
                AppRouter._action(
                  context,
                  label: 'Mis programaciones',
                  route: AppRoutes.programming,
                  icon: Icons.calendar_today_outlined,
                ),
                AppRouter._action(
                  context,
                  label: 'Ver seguimiento',
                  route: AppRoutes.tracking,
                  icon: Icons.map_outlined,
                  outlined: true,
                ),
              ],
            ),

      widget.createProgrammingController != null
          ? CitizenProgrammingPage(
              createController: widget.createProgrammingController!,
              showUpcomingInitially: true,
              active: _selectedIndex == 1,
            )
          : ProgrammingListPage(
              actions: [
                AppRouter._action(
                  context,
                  label: 'Ver detalle de programación',
                  route: AppRoutes.programmingDetail,
                  icon: Icons.event_note,
                ),
              ],
            ),

      widget.createHistoryController != null
          ? CitizenHistoryTab(
              createController: widget.createHistoryController!,
              active: _selectedIndex == 2,
            )
          : HistoryListPage(
              actions: [
                AppRouter._action(
                  context,
                  label: 'Ver detalle del recorrido',
                  route: AppRoutes.historyDetail,
                  icon: Icons.receipt_long_outlined,
                ),
              ],
            ),

      const SessionProfilePage(),
    ];

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          await _handleBack();
        }
      },
      child: Scaffold(
        body: IndexedStack(index: _selectedIndex, children: pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded),
              label: 'Servicios',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history_rounded),
              label: 'Historial',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
