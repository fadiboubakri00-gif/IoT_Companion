import 'package:dio/dio.dart';

import '../../domain/models/device.dart';
import '../../utils/result.dart';
import '../model/device_dto.dart';
import '../services/local/encrypted_cache_service.dart';
import 'device_repository.dart';

/// Production [DeviceRepository] fetching the fleet from `GET /api/devices`,
/// persisting snapshots in [EncryptedCacheService], and falling back to cached
/// read-only data when offline or unreachable.
class DeviceRepositoryRemote implements DeviceRepository {
  DeviceRepositoryRemote({required this._apiDio, required this._cacheService});

  static const String devicesEndpoint = '/api/devices';

  final Dio _apiDio;
  final EncryptedCacheService _cacheService;

  @override
  Future<Result<DeviceSnapshot>> getDevices({bool forceRefresh = false}) async {
    try {
      final response = await _apiDio.get<dynamic>(devicesEndpoint);
      final rawList = _extractDeviceList(response.data);
      final dtos = rawList
          .whereType<Map<String, dynamic>>()
          .map(DeviceDto.fromJson)
          .toList(growable: false);

      final syncedAt = DateTime.now();
      await _cacheService.replaceDevices(
        dtos.map((d) => d.toCompanion()).toList(growable: false),
        syncedAt: syncedAt,
      );

      return Result.ok(
        DeviceSnapshot(
          devices: dtos.map((d) => d.toDomain()).toList(growable: false),
          isFromCache: false,
          lastSyncedAt: syncedAt,
        ),
      );
    } on DioException catch (e) {
      return _fallbackToCache(
        'Impossible de joindre le serveur (${e.response?.statusCode ?? 'réseau'}).',
      );
    } on FormatException {
      return _fallbackToCache('Format de liste d\'appareils invalide.');
    } on Exception catch (e) {
      return _fallbackToCache('Erreur inattendue : $e');
    }
  }

  Future<Result<DeviceSnapshot>> _fallbackToCache(String errorMessage) async {
    final rows = await _cacheService.getCachedDevices();
    final lastSyncedAt = await _cacheService.getLastSyncedAt();
    if (rows.isNotEmpty) {
      return Result.ok(
        DeviceSnapshot(
          devices: rows
              .map(DeviceCacheMapper.fromCached)
              .toList(growable: false),
          isFromCache: true,
          lastSyncedAt: lastSyncedAt,
        ),
      );
    }
    return Result.error(Exception(errorMessage));
  }

  List<dynamic> _extractDeviceList(Object? data) {
    if (data is List) return data;
    if (data is Map<String, dynamic>) {
      final items = data['items'] ?? data['devices'] ?? data['data'];
      if (items is List) return items;
    }
    throw const FormatException('Expected a JSON list of devices.');
  }
}
