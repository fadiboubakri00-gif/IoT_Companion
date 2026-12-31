import '../../domain/models/device.dart';
import '../../utils/result.dart';

/// Single Source of Truth (SSOT) contract for supervising the IoT device fleet
/// with offline-first read-only fallback backed by the encrypted local cache.
abstract interface class DeviceRepository {
  /// Fetches accessible devices along with sync metadata ([DeviceSnapshot]).
  /// Falls back to the encrypted local cache when offline.
  Future<Result<DeviceSnapshot>> getDevices({bool forceRefresh = false});
}
