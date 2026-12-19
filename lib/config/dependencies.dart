import 'dart:typed_data';

import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/auth_repository_local.dart';
import '../data/repositories/auth_repository_remote.dart';
import '../data/services/dpop_crypto_service.dart';
import '../data/services/http_api_client.dart';
import '../data/services/secure_storage_service.dart';
import '../ui/login/login_view_model.dart';

/// Application environment configuration passed via `--dart-define`.
abstract final class AppConfig {
  /// HTTPS base URL of the .NET backend API (e.g. Tailscale Funnel `*.ts.net`
  /// or Azure production endpoint). Defaults to a placeholder HTTPS origin.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://iot-companion.example.ts.net',
  );
}

/// Dependency injection providers for decoupled local development and tests.
/// Uses [AuthRepositoryLocal] with simulated MFA / role resolution.
List<SingleChildWidget> providersLocal({
  TokenStorage? tokenStorage,
  DpopCryptoService? dpopService,
  AuthRepository? authRepository,
  String validMfaCode = '123456',
  Duration simulatedDelay = Duration.zero,
}) {
  return [
    if (tokenStorage != null) Provider<TokenStorage>.value(value: tokenStorage),
    if (dpopService != null)
      Provider<DpopCryptoService>.value(value: dpopService),
    ChangeNotifierProvider<AuthRepository>(
      create: (_) =>
          authRepository ??
          AuthRepositoryLocal(
            tokenStorage: tokenStorage,
            dpopService: dpopService,
            validMfaCode: validMfaCode,
            simulatedDelay: simulatedDelay,
          ),
    ),
    ChangeNotifierProvider<LoginViewModel>(
      create: (context) =>
          LoginViewModel(authRepository: context.read<AuthRepository>()),
    ),
  ];
}

/// Dependency injection providers for the remote HTTPS backend environment.
/// Uses hardware-backed [SecureStorageService], ES256 [DpopCryptoService],
/// [HttpApiClient] (with optional `ISRG Root X1` pinning), and
/// [AuthRepositoryRemote].
List<SingleChildWidget> providersRemote({
  String baseUrl = AppConfig.apiBaseUrl,
  Uint8List? pinnedRootCertBytes,
  TokenStorage? tokenStorage,
  DpopCryptoService? dpopService,
}) {
  final storage = tokenStorage ?? SecureStorageService();
  final dpop = dpopService ?? DpopCryptoService();
  late final AuthRepositoryRemote authRepository;

  final apiClient = HttpApiClient(
    baseUrl: baseUrl,
    tokenStorage: storage,
    dpopService: dpop,
    pinnedRootCertBytes: pinnedRootCertBytes,
    onSessionExpired: () => authRepository.clearSession(),
  );

  authRepository = AuthRepositoryRemote(
    authDio: apiClient.authDio,
    apiDio: apiClient.dio,
    tokenStorage: storage,
    dpopService: dpop,
  );

  return [
    Provider<TokenStorage>.value(value: storage),
    Provider<DpopCryptoService>.value(value: dpop),
    Provider<HttpApiClient>.value(value: apiClient),
    ChangeNotifierProvider<AuthRepository>.value(value: authRepository),
    ChangeNotifierProvider<LoginViewModel>(
      create: (context) =>
          LoginViewModel(authRepository: context.read<AuthRepository>()),
    ),
  ];
}
