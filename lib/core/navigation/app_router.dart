import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/widgets/app_button.dart';

import '../../features/welcome/presentation/welcome_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/zone/presentation/zone_page.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/programming/presentation/programming_list_page.dart';
import '../../features/programming/presentation/programming_detail_page.dart';
import '../../features/tracking/presentation/tracking_page.dart';
import '../../features/rating/presentation/rating_page.dart';
import '../../features/history/presentation/history_list_page.dart';
import '../../features/history/presentation/history_detail_page.dart';
import '../../features/profile/presentation/profile_page.dart';

abstract final class AppRoutes {
  static const welcome = '/';
  static const login = '/login';
  static const register = '/register';
  static const zone = '/zone';
  static const main = '/main';
  static const programming = '/programming';
  static const programmingDetail = '/programming/detail';
  static const tracking = '/tracking';
  static const rating = '/rating';
  static const historyDetail = '/history/detail';
}

abstract final class AppRouter {
  static Map<String, WidgetBuilder> get routes => {
    AppRoutes.welcome: (context) => WelcomePage(
      actions: [
        _action(
          context,
          label: 'Iniciar sesión',
          route: AppRoutes.login,
          icon: Icons.login,
        ),
        _action(
          context,
          label: 'Crear cuenta',
          route: AppRoutes.register,
          icon: Icons.person_add_alt_1,
          outlined: true,
        ),
      ],
    ),

    AppRoutes.login: (context) => LoginPage(
      actions: [
        _action(
          context,
          label: 'Continuar (provisional)',
          route: AppRoutes.zone,
          icon: Icons.arrow_forward,
        ),
      ],
    ),

    AppRoutes.register: (context) => RegisterPage(
      actions: [
        _action(
          context,
          label: 'Continuar (provisional)',
          route: AppRoutes.zone,
          icon: Icons.arrow_forward,
        ),
      ],
    ),

    AppRoutes.zone: (context) => ZonePage(
      actions: [
        _action(
          context,
          label: 'Confirmar zona (provisional)',
          route: AppRoutes.main,
          icon: Icons.check_circle_outline,
          clearStack: true,
        ),
      ],
    ),

    AppRoutes.main: (context) => const MainNavigationPage(),

    AppRoutes.programming: (context) => ProgrammingListPage(
      actions: [
        _action(
          context,
          label: 'Ver detalle de programación',
          route: AppRoutes.programmingDetail,
          icon: Icons.event_note,
        ),
      ],
    ),

    AppRoutes.programmingDetail: (context) => ProgrammingDetailPage(
      actions: [
        _action(
          context,
          label: 'Ver seguimiento',
          route: AppRoutes.tracking,
          icon: Icons.map_outlined,
        ),
      ],
    ),

    AppRoutes.tracking: (context) => const TrackingPage(),

    AppRoutes.historyDetail: (context) => HistoryDetailPage(
      actions: [
        _action(
          context,
          label: 'Calificar servicio',
          route: AppRoutes.rating,
          icon: Icons.star_outline,
        ),
      ],
    ),

    AppRoutes.rating: (context) => const RatingPage(),
  };

  static Widget _action(
    BuildContext context, {
    required String label,
    required String route,
    IconData? icon,
    bool outlined = false,
    bool clearStack = false,
  }) {
    return AppButton(
      label: label,
      icon: icon,
      isOutlined: outlined,
      onPressed: () {
        if (clearStack) {
          Navigator.of(context)
              .pushNamedAndRemoveUntil(route, (previousRoute) => false);
        } else {
          Navigator.of(context).pushNamed(route);
        }
      },
    );
  }
}

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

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
      HomePage(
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

      HistoryListPage(
        actions: [
          AppRouter._action(
            context,
            label: 'Ver detalle del recorrido',
            route: AppRoutes.historyDetail,
            icon: Icons.receipt_long_outlined,
          ),
        ],
      ),

      ProfilePage(
        actions: [
          AppRouter._action(
            context,
            label: 'Cerrar sesión (provisional)',
            route: AppRoutes.welcome,
            icon: Icons.logout,
            outlined: true,
            clearStack: true,
          ),
        ],
      ),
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
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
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
