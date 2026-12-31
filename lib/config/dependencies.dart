import 'dart:typed_data';

import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../data/repositories/alert_repository.dart';
import '../data/repositories/alert_repository_local.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/auth_repository_local.dart';
import '../data/repositories/auth_repository_remote.dart';
import '../data/repositories/device_repository.dart';
import '../data/repositories/device_repository_local.dart';
import '../data/repositories/device_repository_remote.dart';
import '../data/services/dpop_crypto_service.dart';
import '../data/services/http_api_client.dart';
import '../data/services/local/encrypted_cache_service.dart';
import '../data/services/secure_storage_service.dart';
import '../domain/use_cases/load_dashboard_use_case.dart';
import '../ui/dashboard/dashboard_view_model.dart';
import '../ui/devices/device_list_view_model.dart';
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
/// Uses [AuthRepositoryLocal], [DeviceRepositoryLocal], and
/// [AlertRepositoryLocal] (minimal Sprint 2 stub).
List<SingleChildWidget> providersLocal({
  TokenStorage? tokenStorage,
  DpopCryptoService? dpopService,
  EncryptedCacheService? cacheService,
  AuthRepository? authRepository,
  DeviceRepository? deviceRepository,
  AlertRepository? alertRepository,
  bool useEncryptedDiskCache = false,
  String validMfaCode = '123456',
  Duration simulatedDelay = Duration.zero,
}) {
  final storage =
      tokenStorage ?? (useEncryptedDiskCache ? SecureStorageService() : null);
  final ownsCache =
      cacheService == null && useEncryptedDiskCache && storage != null;
  final cache =
      cacheService ??
      (ownsCache
          ? EncryptedCacheService.encrypted(tokenStorage: storage)
          : null);

  return [
    if (storage != null) Provider<TokenStorage>.value(value: storage),
    if (dpopService != null)
      Provider<DpopCryptoService>.value(value: dpopService),
    if (cache != null)
      Provider<EncryptedCacheService>(
        create: (_) => cache,
        dispose: (_, value) {
          if (ownsCache) value.close();
        },
      ),
    ChangeNotifierProvider<AuthRepository>(
      create: (_) =>
          authRepository ??
          AuthRepositoryLocal(
            tokenStorage: storage,
            dpopService: dpopService,
            encryptedCacheService: cache,
            validMfaCode: validMfaCode,
            simulatedDelay: simulatedDelay,
          ),
    ),
    Provider<DeviceRepository>(
      create: (_) =>
          deviceRepository ??
          DeviceRepositoryLocal(
            cacheService: cache,
            simulatedDelay: simulatedDelay,
          ),
    ),
    Provider<AlertRepository>(
      create: (_) => alertRepository ?? AlertRepositoryLocal(),
    ),
    Provider<LoadDashboardUseCase>(
      create: (context) => LoadDashboardUseCase(
        deviceRepository: context.read<DeviceRepository>(),
        alertRepository: context.read<AlertRepository>(),
      ),
    ),
    ChangeNotifierProvider<LoginViewModel>(
      create: (context) =>
          LoginViewModel(authRepository: context.read<AuthRepository>()),
    ),
    ChangeNotifierProvider<DashboardViewModel>(
      create: (context) => DashboardViewModel(
        loadDashboardUseCase: context.read<LoadDashboardUseCase>(),
      ),
    ),
    ChangeNotifierProvider<DeviceListViewModel>(
      create: (context) => DeviceListViewModel(
        deviceRepository: context.read<DeviceRepository>(),
      ),
    ),
  ];
}

/// Dependency injection providers for the remote HTTPS backend environment.
/// Uses hardware-backed [SecureStorageService], ES256 [DpopCryptoService],
/// [EncryptedCacheService] (owning the lazily opened encrypted `sqlite3mc`
/// database), [HttpApiClient], and remote repositories with offline-first read
/// fallback.
List<SingleChildWidget> providersRemote({
  String baseUrl = AppConfig.apiBaseUrl,
  Uint8List? pinnedRootCertBytes,
  TokenStorage? tokenStorage,
  DpopCryptoService? dpopService,
  EncryptedCacheService? cacheService,
  AlertRepository? alertRepository,
}) {
  final storage = tokenStorage ?? SecureStorageService();
  final dpop = dpopService ?? DpopCryptoService();
  final ownsCache = cacheService == null;
  final cache =
      cacheService ?? EncryptedCacheService.encrypted(tokenStorage: storage);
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
    encryptedCacheService: cache,
  );

  final deviceRepository = DeviceRepositoryRemote(
    apiDio: apiClient.dio,
    cacheService: cache,
  );

  return [
    Provider<TokenStorage>.value(value: storage),
    Provider<DpopCryptoService>.value(value: dpop),
    Provider<EncryptedCacheService>(
      create: (_) => cache,
      dispose: (_, value) {
        if (ownsCache) value.close();
      },
    ),
    Provider<HttpApiClient>.value(value: apiClient),
    ChangeNotifierProvider<AuthRepository>.value(value: authRepository),
    Provider<DeviceRepository>.value(value: deviceRepository),
    Provider<AlertRepository>.value(
      value: alertRepository ?? AlertRepositoryLocal(),
    ),
    Provider<LoadDashboardUseCase>(
      create: (context) => LoadDashboardUseCase(
        deviceRepository: context.read<DeviceRepository>(),
        alertRepository: context.read<AlertRepository>(),
      ),
    ),
    ChangeNotifierProvider<LoginViewModel>(
      create: (context) =>
          LoginViewModel(authRepository: context.read<AuthRepository>()),
    ),
    ChangeNotifierProvider<DashboardViewModel>(
      create: (context) => DashboardViewModel(
        loadDashboardUseCase: context.read<LoadDashboardUseCase>(),
      ),
    ),
    ChangeNotifierProvider<DeviceListViewModel>(
      create: (context) => DeviceListViewModel(
        deviceRepository: context.read<DeviceRepository>(),
      ),
    ),
  ];
}
