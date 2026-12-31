import '../../domain/models/device.dart';
import '../../utils/result.dart';
import '../model/device_dto.dart';
import '../services/local/encrypted_cache_service.dart';
import 'device_repository.dart';

/// Local in-memory + optional encrypted-cache implementation of
/// [DeviceRepository] for decoupled development (`main_local.dart`) and tests.
class DeviceRepositoryLocal implements DeviceRepository {
  DeviceRepositoryLocal({
    this._cacheService,
    List<Device>? seedDevices,
    this.simulateOffline = false,
    this._simulatedDelay = Duration.zero,
  }) : _seedDevices = seedDevices ?? defaultSeedDevices;

  final EncryptedCacheService? _cacheService;
  final List<Device> _seedDevices;
  final Duration _simulatedDelay;
  bool simulateOffline;

  static final List<Device> defaultSeedDevices = [
    Device(
      id: 'DEV-A01',
      name: 'Capteur Température Serre',
      status: DeviceStatus.online,
      batteryLevel: 88,
      groupName: 'Serre Nord',
      lastReading: '22.4 °C',
      lastSeenAt: DateTime(2026, 12, 26, 19, 45),
    ),
    Device(
      id: 'DEV-A02',
      name: 'Capteur Humidité Serre',
      status: DeviceStatus.online,
      batteryLevel: 76,
      groupName: 'Serre Nord',
      lastReading: '61 %',
      lastSeenAt: DateTime(2026, 12, 26, 19, 44),
    ),
    Device(
      id: 'DEV-A03',
      name: 'Vanne Irrigation Principale',
      status: DeviceStatus.online,
      batteryLevel: 14,
      groupName: 'Serre Nord',
      lastReading: 'Fermée',
      lastSeenAt: DateTime(2026, 12, 26, 19, 40),
    ),
    Device(
      id: 'DEV-B01',
      name: 'Station Météo Sud',
      status: DeviceStatus.offline,
      batteryLevel: 11,
      groupName: 'Champ Sud',
      lastReading: '18.2 °C',
      lastSeenAt: DateTime(2026, 12, 26, 14, 12),
    ),
    Device(
      id: 'DEV-B02',
      name: 'Sonde Sol Parcelle B',
      status: DeviceStatus.online,
      batteryLevel: 64,
      groupName: 'Champ Sud',
      lastReading: '42 %',
      lastSeenAt: DateTime(2026, 12, 26, 19, 43),
    ),
    Device(
      id: 'DEV-C01',
      name: 'Contrôleur Chambre Froide',
      status: DeviceStatus.online,
      batteryLevel: 95,
      groupName: 'Entrepôt',
      lastReading: '3.1 °C',
      lastSeenAt: DateTime(2026, 12, 26, 19, 45),
    ),
    Device(
      id: 'DEV-C02',
      name: 'Détecteur Porte Entrepôt',
      status: DeviceStatus.offline,
      batteryLevel: 18,
      groupName: 'Entrepôt',
      lastReading: 'Fermée',
      lastSeenAt: DateTime(2026, 12, 26, 16, 30),
    ),
    Device(
      id: 'DEV-C03',
      name: 'Compteur Énergie Principal',
      status: DeviceStatus.online,
      batteryLevel: 100,
      groupName: 'Entrepôt',
      lastReading: '4.8 kW',
      lastSeenAt: DateTime(2026, 12, 26, 19, 45),
    ),
  ];

  @override
  Future<Result<DeviceSnapshot>> getDevices({bool forceRefresh = false}) async {
    if (_simulatedDelay > Duration.zero) {
      await Future<void>.delayed(_simulatedDelay);
    }

    if (simulateOffline) {
      final cache = _cacheService;
      if (cache != null) {
        final rows = await cache.getCachedDevices();
        final lastSyncedAt = await cache.getLastSyncedAt();
        if (rows.isNotEmpty) {
          return Result.ok(
            DeviceSnapshot(
              devices: rows.map(DeviceCacheMapper.fromCached).toList(),
              isFromCache: true,
              lastSyncedAt: lastSyncedAt,
            ),
          );
        }
      }
      return Result.error(
        Exception(
          'Hors connexion et aucune donnée locale disponible pour les appareils.',
        ),
      );
    }

    final now = DateTime.now();
    await _cacheService?.replaceDevices(
      _seedDevices.map(DeviceCacheMapper.toCompanion).toList(),
      syncedAt: now,
    );

    return Result.ok(
      DeviceSnapshot(
        devices: List<Device>.unmodifiable(_seedDevices),
        isFromCache: false,
        lastSyncedAt: now,
      ),
    );
  }
}
