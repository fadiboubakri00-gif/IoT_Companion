import 'package:go_router/go_router.dart';

import '../data/repositories/auth_repository.dart';
import '../ui/dashboard/dashboard_screen.dart';
import '../ui/dashboard/dashboard_view_model.dart';
import '../ui/devices/device_list_screen.dart';
import '../ui/devices/device_list_view_model.dart';
import '../ui/login/login_screen.dart';
import '../ui/login/login_view_model.dart';

/// Route path constants for the application.
abstract final class AppRoutes {
  static const String login = '/login';
  static const String dashboard = '/dashboard';
  static const String devices = '/devices';
}

/// Builds the reactive [GoRouter] bound to [authRepository].
/// Any session expiration or logout triggers an immediate redirect to `/login`.
GoRouter createAppRouter({
  required AuthRepository authRepository,
  required LoginViewModel loginViewModel,
  required DashboardViewModel dashboardViewModel,
  required DeviceListViewModel deviceListViewModel,
}) {
  return GoRouter(
    initialLocation: AppRoutes.dashboard,
    refreshListenable: authRepository,
    redirect: (context, state) {
      final isAuthenticated = authRepository.isAuthenticated;
      final isGoingToLogin = state.matchedLocation == AppRoutes.login;

      if (!isAuthenticated && !isGoingToLogin) {
        return AppRoutes.login;
      }
      if (isAuthenticated && isGoingToLogin) {
        return AppRoutes.dashboard;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => LoginScreen(viewModel: loginViewModel),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (context, state) => DashboardScreen(
          viewModel: dashboardViewModel,
          authRepository: authRepository,
        ),
      ),
      GoRoute(
        path: AppRoutes.devices,
        builder: (context, state) =>
            DeviceListScreen(viewModel: deviceListViewModel),
      ),
    ],
  );
}
