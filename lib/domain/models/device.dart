/// Connection state of a supervised IoT device.
enum DeviceStatus {
  online,
  offline;

  static DeviceStatus fromApi(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'online':
      case 'en ligne':
      case 'active':
        return DeviceStatus.online;
      case 'offline':
      case 'hors ligne':
      default:
        return DeviceStatus.offline;
    }
  }

  String get apiValue => this == DeviceStatus.online ? 'online' : 'offline';

  String get displayLabel =>
      this == DeviceStatus.online ? 'En ligne' : 'Hors ligne';
}

/// Immutable domain model representing an IoT device in the fleet.
class Device {
  const Device({
    required this.id,
    required this.name,
    required this.status,
    this.batteryLevel,
    this.groupName,
    this.lastReading,
    this.lastSeenAt,
  });

  static const int lowBatteryThreshold = 20;

  final String id;
  final String name;
  final DeviceStatus status;
  final int? batteryLevel;
  final String? groupName;
  final String? lastReading;
  final DateTime? lastSeenAt;

  bool get isOnline => status == DeviceStatus.online;
  bool get isOffline => status == DeviceStatus.offline;
  bool get isLowBattery =>
      batteryLevel != null && batteryLevel! < lowBatteryThreshold;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Device &&
        other.id == id &&
        other.name == name &&
        other.status == status &&
        other.batteryLevel == batteryLevel &&
        other.groupName == groupName &&
        other.lastReading == lastReading &&
        other.lastSeenAt == lastSeenAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    status,
    batteryLevel,
    groupName,
    lastReading,
    lastSeenAt,
  );
}

/// Result wrapper carrying the device list together with sync provenance so
/// the UI can display [OfflineBanner] when serving cached data.
class DeviceSnapshot {
  const DeviceSnapshot({
    required this.devices,
    required this.isFromCache,
    this.lastSyncedAt,
  });

  final List<Device> devices;
  final bool isFromCache;
  final DateTime? lastSyncedAt;
}
