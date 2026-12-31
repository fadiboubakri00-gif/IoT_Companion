import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'config/dependencies.dart';
import 'data/repositories/auth_repository.dart';
import 'routing/app_router.dart';
import 'ui/core/app_theme.dart';
import 'ui/dashboard/dashboard_view_model.dart';
import 'ui/devices/device_list_view_model.dart';
import 'ui/login/login_view_model.dart';

/// Default entry point delegating to the remote environment.
/// Use `lib/main_local.dart` or `lib/main_remote.dart` explicitly with `-t`.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(IoTCompanionApp(providers: providersRemote()));
}

class IoTCompanionApp extends StatelessWidget {
  const IoTCompanionApp({
    required this.providers,
    super.key,
  });

  final List<SingleChildWidget> providers;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: providers,
      child: const _IoTCompanionRouterHost(),
    );
  }
}

class _IoTCompanionRouterHost extends StatefulWidget {
  const _IoTCompanionRouterHost();

  @override
  State<_IoTCompanionRouterHost> createState() =>
      _IoTCompanionRouterHostState();
}

class _IoTCompanionRouterHostState extends State<_IoTCompanionRouterHost> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createAppRouter(
      authRepository: context.read<AuthRepository>(),
      loginViewModel: context.read<LoginViewModel>(),
      dashboardViewModel: context.read<DashboardViewModel>(),
      deviceListViewModel: context.read<DeviceListViewModel>(),
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'IoT Companion',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.light,
      routerConfig: _router,
    );
  }
}
