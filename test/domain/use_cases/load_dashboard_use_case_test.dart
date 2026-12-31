import 'package:flutter_test/flutter_test.dart';
import 'package:iot_mompanion_mobile/data/repositories/alert_repository_local.dart';
import 'package:iot_mompanion_mobile/data/repositories/device_repository_local.dart';
import 'package:iot_mompanion_mobile/domain/models/alert.dart';
import 'package:iot_mompanion_mobile/domain/models/device.dart';
import 'package:iot_mompanion_mobile/domain/use_cases/load_dashboard_use_case.dart';
import 'package:iot_mompanion_mobile/utils/result.dart';

void main() {
  test(
    'LoadDashboardUseCase aggregates device and active alert counts',
    () async {
      final deviceRepo = DeviceRepositoryLocal(
        seedDevices: const [
          Device(
            id: '1',
            name: 'A',
            status: DeviceStatus.online,
            batteryLevel: 90,
          ),
          Device(
            id: '2',
            name: 'B',
            status: DeviceStatus.online,
            batteryLevel: 15,
          ),
          Device(
            id: '3',
            name: 'C',
            status: DeviceStatus.offline,
            batteryLevel: 10,
          ),
        ],
      );
      final alertRepo = AlertRepositoryLocal(
        seedAlerts: [
          Alert(
            id: 'A1',
            title: 'Active 1',
            severity: AlertSeverity.critical,
            timestamp: DateTime(2026, 12, 26),
          ),
          Alert(
            id: 'A2',
            title: 'Acked',
            severity: AlertSeverity.info,
            timestamp: DateTime(2026, 12, 26),
            acknowledged: true,
          ),
        ],
      );

      final useCase = LoadDashboardUseCase(
        deviceRepository: deviceRepo,
        alertRepository: alertRepo,
      );

      final result = await useCase();
      expect(result, isA<Ok<DashboardSummary>>());
      final summary = (result as Ok<DashboardSummary>).value;
      expect(summary.totalDevices, 3);
      expect(summary.onlineCount, 2);
      expect(summary.offlineCount, 1);
      expect(summary.lowBatteryCount, 2);
      expect(summary.activeAlertsCount, 1);
      expect(summary.isFromCache, isFalse);
    },
  );
}
