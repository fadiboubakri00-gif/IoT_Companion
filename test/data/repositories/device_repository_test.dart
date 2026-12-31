import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_mompanion_mobile/data/repositories/device_repository_local.dart';
import 'package:iot_mompanion_mobile/data/repositories/device_repository_remote.dart';
import 'package:iot_mompanion_mobile/data/services/http_api_client.dart';
import 'package:iot_mompanion_mobile/data/services/local/encrypted_cache_service.dart';
import 'package:iot_mompanion_mobile/domain/models/device.dart';
import 'package:iot_mompanion_mobile/utils/result.dart';

import '../../test_helpers.dart';

void main() {
  group('DeviceRepositoryRemote', () {
    test(
      'caches online response and falls back to cache when offline',
      () async {
        final storage = InMemoryTokenStorage(
          accessToken: 'jwt',
          refreshToken: 'refresh',
        );
        final dpop = createTestDpopService();
        await dpop.initialize();
        final cache = EncryptedCacheService.inMemory(tokenStorage: storage);
        addTearDown(cache.close);

        var online = true;
        final client = HttpApiClient(
          baseUrl: 'https://iot.example.ts.net',
          tokenStorage: storage,
          dpopService: dpop,
          httpClientAdapter: FakeHttpClientAdapter((options) async {
            if (!online) {
              throw DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
              );
            }
            return jsonResponse([
              {
                'id': 'DEV-A01',
                'name': 'Capteur Température',
                'status': 'online',
                'batteryLevel': 85,
                'groupName': 'Serre Nord',
                'lastReading': '22.4 °C',
              },
              {
                'id': 'DEV-B01',
                'name': 'Station Météo',
                'status': 'offline',
                'batteryLevel': 12,
                'groupName': 'Champ Sud',
                'lastReading': '18.0 °C',
              },
            ]);
          }),
        );

        final repo = DeviceRepositoryRemote(
          apiDio: client.dio,
          cacheService: cache,
        );

        final onlineResult = await repo.getDevices();
        expect(onlineResult, isA<Ok<DeviceSnapshot>>());
        final onlineSnap = (onlineResult as Ok<DeviceSnapshot>).value;
        expect(onlineSnap.isFromCache, isFalse);
        expect(onlineSnap.devices.length, 2);
        expect(onlineSnap.lastSyncedAt, isNotNull);

        // Go offline: should return cached snapshot with isFromCache == true.
        online = false;
        final offlineResult = await repo.getDevices();
        expect(offlineResult, isA<Ok<DeviceSnapshot>>());
        final offlineSnap = (offlineResult as Ok<DeviceSnapshot>).value;
        expect(offlineSnap.isFromCache, isTrue);
        expect(offlineSnap.devices.length, 2);
        expect(offlineSnap.lastSyncedAt, isNotNull);
      },
    );

    test('returns Error when offline and cache is empty', () async {
      final storage = InMemoryTokenStorage();
      final dpop = createTestDpopService();
      await dpop.initialize();
      final cache = EncryptedCacheService.inMemory(tokenStorage: storage);
      addTearDown(cache.close);

      final client = HttpApiClient(
        baseUrl: 'https://iot.example.ts.net',
        tokenStorage: storage,
        dpopService: dpop,
        httpClientAdapter: FakeHttpClientAdapter((options) async {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }),
      );

      final repo = DeviceRepositoryRemote(
        apiDio: client.dio,
        cacheService: cache,
      );

      final result = await repo.getDevices();
      expect(result, isA<Error<DeviceSnapshot>>());
    });
  });

  group('DeviceRepositoryLocal', () {
    test(
      'serves cached data when simulateOffline is true after sync',
      () async {
        final storage = InMemoryTokenStorage();
        final cache = EncryptedCacheService.inMemory(tokenStorage: storage);
        addTearDown(cache.close);

        final repo = DeviceRepositoryLocal(cacheService: cache);

        final first = await repo.getDevices();
        expect(first, isA<Ok<DeviceSnapshot>>());
        expect((first as Ok<DeviceSnapshot>).value.isFromCache, isFalse);

        repo.simulateOffline = true;
        final second = await repo.getDevices();
        expect(second, isA<Ok<DeviceSnapshot>>());
        expect((second as Ok<DeviceSnapshot>).value.isFromCache, isTrue);
      },
    );
  });
}
