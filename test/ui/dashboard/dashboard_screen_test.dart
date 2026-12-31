import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_mompanion_mobile/config/dependencies.dart';
import 'package:iot_mompanion_mobile/data/repositories/auth_repository.dart';
import 'package:iot_mompanion_mobile/data/repositories/device_repository.dart';
import 'package:iot_mompanion_mobile/domain/models/device.dart';
import 'package:iot_mompanion_mobile/ui/core/app_theme.dart';
import 'package:iot_mompanion_mobile/ui/dashboard/dashboard_screen.dart';
import 'package:iot_mompanion_mobile/ui/dashboard/dashboard_view_model.dart';
import 'package:iot_mompanion_mobile/utils/result.dart';
import 'package:provider/provider.dart';

class _CachedDeviceRepository implements DeviceRepository {
  @override
  Future<Result<DeviceSnapshot>> getDevices({bool forceRefresh = false}) async {
    return Result.ok(
      DeviceSnapshot(
        devices: const [
          Device(
            id: 'DEV-A01',
            name: 'Capteur Serre',
            status: DeviceStatus.online,
            batteryLevel: 12,
          ),
          Device(
            id: 'DEV-B01',
            name: 'Station Sud',
            status: DeviceStatus.offline,
            batteryLevel: 70,
          ),
        ],
        isFromCache: true,
        lastSyncedAt: DateTime(2026, 12, 26, 18, 15),
      ),
    );
  }
}

void main() {
  testWidgets('displays fleet counters from providersLocal', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: providersLocal(),
        child: Builder(
          builder: (context) => MaterialApp(
            theme: AppTheme.light(),
            home: DashboardScreen(
              viewModel: context.read<DashboardViewModel>(),
              authRepository: context.read<AuthRepository>(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('stat_online')), findsOneWidget);
    expect(find.byKey(const Key('stat_offline')), findsOneWidget);
    expect(find.byKey(const Key('stat_low_battery')), findsOneWidget);
    expect(find.byKey(const Key('stat_active_alerts')), findsOneWidget);
    expect(find.text('6'), findsOneWidget); // 6 online in default seed
    expect(find.text('2'), findsOneWidget); // 2 offline
    expect(find.text('3'), findsNWidgets(2)); // 3 low battery & 3 active alerts
    expect(find.byKey(const Key('offline_banner')), findsNothing);
  });

  testWidgets('displays OfflineBanner when serving cached data', (
    tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: providersLocal(deviceRepository: _CachedDeviceRepository()),
        child: Builder(
          builder: (context) => MaterialApp(
            theme: AppTheme.light(),
            home: DashboardScreen(
              viewModel: context.read<DashboardViewModel>(),
              authRepository: context.read<AuthRepository>(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('offline_banner')), findsOneWidget);
    expect(find.text('Mode hors connexion'), findsOneWidget);
    expect(find.textContaining('26/12/2026 à 18:15'), findsOneWidget);
  });
}
