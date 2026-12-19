import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/repositories/auth_repository.dart';
import '../ui/core/app_theme.dart';
import '../ui/login/login_screen.dart';
import '../ui/login/login_view_model.dart';

/// Route path constants for the application.
abstract final class AppRoutes {
  static const String login = '/login';
  static const String dashboard = '/dashboard';
}

/// Builds the reactive [GoRouter] bound to [authRepository].
/// Any session expiration or logout triggers an immediate redirect to `/login`.
GoRouter createAppRouter({
  required AuthRepository authRepository,
  required LoginViewModel loginViewModel,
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
        builder: (context, state) =>
            _Sprint1DashboardPlaceholder(authRepository: authRepository),
      ),
    ],
  );
}

/// Temporary post-login landing view for Sprint 1 before Sprint 2 implements
/// the full Dashboard screen. Displays the user fetched from `GET /api/auth/me`.
class _Sprint1DashboardPlaceholder extends StatelessWidget {
  const _Sprint1DashboardPlaceholder({required this.authRepository});

  final AuthRepository authRepository;

  @override
  Widget build(BuildContext context) {
    final user = authRepository.currentUser;
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: Container(
          decoration: const BoxDecoration(
            gradient: AppTheme.topBarGradient,
            border: Border(bottom: BorderSide(color: Color(0xFF9FB3C8))),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            title: const Text('IoT Companion'),
            actions: [
              TextButton.icon(
                onPressed: () => authRepository.logout(),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Déconnexion'),
              ),
            ],
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Session authentifiée',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.headerText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.successBg,
                        border: Border.all(color: AppColors.successBorder),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const Text(
                        'Connexion Zero Trust établie (DPoP + Nested JWT opaque).',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.successText,
                        ),
                      ),
                    ),
                    if (user != null) ...[
                      const SizedBox(height: 16),
                      _InfoRow(label: 'Nom', value: user.fullName),
                      _InfoRow(label: 'E-mail', value: user.email),
                      _InfoRow(label: 'Rôle', value: user.role.displayLabel),
                      _InfoRow(
                        label: 'MFA',
                        value: user.mfaEnabled ? 'Activé' : 'Désactivé',
                      ),
                    ],
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => authRepository.logout(),
                      child: const Text('Se déconnecter'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label :',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: AppColors.text)),
          ),
        ],
      ),
    );
  }
}
