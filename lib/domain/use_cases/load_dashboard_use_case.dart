import '../../data/repositories/alert_repository.dart';
import '../../data/repositories/device_repository.dart';
import '../../utils/result.dart';
import '../models/device.dart';

/// Aggregated fleet summary displayed on the dashboard.
class DashboardSummary {
  const DashboardSummary({
    required this.totalDevices,
    required this.onlineCount,
    required this.offlineCount,
    required this.lowBatteryCount,
    required this.activeAlertsCount,
    required this.devices,
    required this.isFromCache,
    this.lastSyncedAt,
  });

  final int totalDevices;
  final int onlineCount;
  final int offlineCount;
  final int lowBatteryCount;
  final int activeAlertsCount;
  final List<Device> devices;
  final bool isFromCache;
  final DateTime? lastSyncedAt;
}

/// Aggregates device fleet health counters and active unacknowledged alert
/// count for the dashboard screen.
class LoadDashboardUseCase {
  const LoadDashboardUseCase({
    required this._deviceRepository,
    required this._alertRepository,
  });

  final DeviceRepository _deviceRepository;
  final AlertRepository _alertRepository;

  Future<Result<DashboardSummary>> call({bool forceRefresh = false}) async {
    final devicesResult = await _deviceRepository.getDevices(
      forceRefresh: forceRefresh,
    );

    final DeviceSnapshot snapshot;
    switch (devicesResult) {
      case Ok<DeviceSnapshot>(:final value):
        snapshot = value;
      case Error<DeviceSnapshot>(:final error):
        return Result.error(error);
    }

    final alertsCountResult = await _alertRepository.getUnacknowledgedCount();
    final activeAlertsCount = switch (alertsCountResult) {
      Ok<int>(:final value) => value,
      Error<int>() => 0,
    };

    var onlineCount = 0;
    var offlineCount = 0;
    var lowBatteryCount = 0;
    for (final device in snapshot.devices) {
      if (device.isOnline) {
        onlineCount++;
      } else {
        offlineCount++;
      }
      if (device.isLowBattery) {
        lowBatteryCount++;
      }
    }

    return Result.ok(
      DashboardSummary(
        totalDevices: snapshot.devices.length,
        onlineCount: onlineCount,
        offlineCount: offlineCount,
        lowBatteryCount: lowBatteryCount,
        activeAlertsCount: activeAlertsCount,
        devices: snapshot.devices,
        isFromCache: snapshot.isFromCache,
        lastSyncedAt: snapshot.lastSyncedAt,
      ),
    );
  }
}
