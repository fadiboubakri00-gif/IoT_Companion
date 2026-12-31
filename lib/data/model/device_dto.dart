import 'package:drift/drift.dart';

import '../../domain/models/device.dart';
import '../services/local/app_database.dart';

/// DTO used to serialize/deserialize IoT device payloads from the REST API and
/// map them to domain models and encrypted Drift cache rows.
class DeviceDto {
  const DeviceDto({
    required this.id,
    required this.name,
    required this.status,
    this.batteryLevel,
    this.groupName,
    this.lastReading,
    this.lastSeenAt,
  });

  final String id;
  final String name;
  final String status;
  final int? batteryLevel;
  final String? groupName;
  final String? lastReading;
  final DateTime? lastSeenAt;

  factory DeviceDto.fromJson(Map<String, dynamic> json) {
    final rawBattery = json['batteryLevel'] ?? json['battery'];
    final rawLastSeen = json['lastSeenAt'] ?? json['lastSeen'];
    return DeviceDto(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? json['label'] ?? json['id'] ?? '').toString(),
      status: (json['status'] ?? 'offline').toString(),
      batteryLevel: rawBattery is num ? rawBattery.round() : null,
      groupName: (json['groupName'] ?? json['group']) as String?,
      lastReading: (json['lastReading'] ?? json['telemetry'])?.toString(),
      lastSeenAt: rawLastSeen is String ? DateTime.tryParse(rawLastSeen) : null,
    );
  }

  Device toDomain() => Device(
    id: id,
    name: name,
    status: DeviceStatus.fromApi(status),
    batteryLevel: batteryLevel,
    groupName: groupName,
    lastReading: lastReading,
    lastSeenAt: lastSeenAt,
  );

  CachedDevicesCompanion toCompanion() => CachedDevicesCompanion.insert(
    id: id,
    name: name,
    status: DeviceStatus.fromApi(status).apiValue,
    batteryLevel: Value(batteryLevel),
    groupName: Value(groupName),
    lastReading: Value(lastReading),
    lastSeenAt: Value(lastSeenAt),
  );
}

/// Mapping helpers between domain [Device] entities and Drift [CachedDevice] rows.
abstract final class DeviceCacheMapper {
  static Device fromCached(CachedDevice row) => Device(
    id: row.id,
    name: row.name,
    status: DeviceStatus.fromApi(row.status),
    batteryLevel: row.batteryLevel,
    groupName: row.groupName,
    lastReading: row.lastReading,
    lastSeenAt: row.lastSeenAt,
  );

  static CachedDevicesCompanion toCompanion(Device device) =>
      CachedDevicesCompanion.insert(
        id: device.id,
        name: device.name,
        status: device.status.apiValue,
        batteryLevel: Value(device.batteryLevel),
        groupName: Value(device.groupName),
        lastReading: Value(device.lastReading),
        lastSeenAt: Value(device.lastSeenAt),
      );
}
