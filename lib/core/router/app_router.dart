import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:napnap/features/map/presentation/pages/map_home_page.dart';

class AppRoutes {
  AppRoutes._();

  static const String home = '/';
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
    ],
  );
});
