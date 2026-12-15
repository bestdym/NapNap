import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/features/alarm/presentation/pages/add_alarm_page.dart';
import 'package:napnap/features/map/presentation/pages/map_home_page.dart';
import 'package:napnap/features/settings/presentation/pages/settings_page.dart';

class AppRoutes {
  AppRoutes._();

  static const String home = '/';
  static const String addAlarm = '/add-alarm';
  static const String settings = '/settings';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        builder: (context, state) => const MapHomePage(),
      ),
      GoRoute(
        path: AppRoutes.addAlarm,
        name: 'addAlarm',
        builder: (context, state) {
          final initialPoint =
              state.extra is LatLng ? state.extra as LatLng : null;
          return AddAlarmPage(initialPoint: initialPoint);
        },
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        builder: (context, state) => const SettingsPage(),
      ),
    ],
  );
});
