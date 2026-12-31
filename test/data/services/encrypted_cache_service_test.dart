import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_mompanion_mobile/data/repositories/auth_repository_local.dart';
import 'package:iot_mompanion_mobile/data/services/local/app_database.dart';
import 'package:iot_mompanion_mobile/data/services/local/encrypted_cache_service.dart';
import 'package:path/path.dart' as p;

import '../../test_helpers.dart';

void main() {
  group('EncryptedCacheService', () {
    test(
      'persists devices, sync metadata, closes DB, deletes key, and lazily reopens',
      () async {
        final storage = InMemoryTokenStorage();
        await storage.getOrCreateDatabaseKey();
        var openedCount = 0;
        final cache = EncryptedCacheService(
          tokenStorage: storage,
          databaseFactory: () {
            openedCount++;
            return AppDatabase.inMemory();
          },
          databaseFileResolver: () async => null,
        );
        addTearDown(cache.close);

        expect(cache.isOpen, isFalse);

        final syncedAt = DateTime(2026, 12, 26, 20, 0);
        await cache.replaceDevices(
          [
            CachedDevicesCompanion.insert(
              id: 'DEV-01',
              name: 'Capteur Nord',
              status: 'online',
              batteryLevel: const Value(80),
              groupName: const Value('Serre Nord'),
            ),
          ],
          syncedAt: syncedAt,
        );

        expect(cache.isOpen, isTrue);
        expect(openedCount, 1);
        final rows = await cache.getCachedDevices();
        expect(rows.length, 1);
        expect(rows.first.id, 'DEV-01');
        expect(await cache.getLastSyncedAt(), syncedAt);

        await cache.clearAll();

        expect(cache.isOpen, isFalse);
        expect(storage.databaseKey, isNull);
        expect(storage.deleteDbKeyCalls, 1);

        // Next read lazily opens a brand-new empty DB.
        expect(await cache.getCachedDevices(), isEmpty);
        expect(await cache.getLastSyncedAt(), isNull);
        expect(cache.isOpen, isTrue);
        expect(openedCount, 2);
      },
    );

    test(
      'clearAll() deletes .db file and -wal/-shm/-journal sidecars from disk',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('iot_cache_test_');
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final dbFile = File(p.join(tempDir.path, AppDatabase.dbFileName));
        final walFile = File('${dbFile.path}-wal');
        final shmFile = File('${dbFile.path}-shm');
        final journalFile = File('${dbFile.path}-journal');

        await dbFile.writeAsString('old-encrypted-db');
        await walFile.writeAsString('old-wal');
        await shmFile.writeAsString('old-shm');
        await journalFile.writeAsString('old-journal');

        final storage = InMemoryTokenStorage(databaseKey: 'old-key');
        final cache = EncryptedCacheService(
          tokenStorage: storage,
          databaseFactory: AppDatabase.inMemory,
          databaseFileResolver: () async => dbFile,
        );
        addTearDown(cache.close);

        await cache.clearAll();

        expect(await dbFile.exists(), isFalse);
        expect(await walFile.exists(), isFalse);
        expect(await shmFile.exists(), isFalse);
        expect(await journalFile.exists(), isFalse);
        expect(storage.databaseKey, isNull);
        expect(storage.deleteDbKeyCalls, 1);
      },
    );

    test('AuthRepositoryLocal.clearSession() purges encrypted cache', () async {
      final storage = InMemoryTokenStorage();
      await storage.getOrCreateDatabaseKey();
      final cache = EncryptedCacheService.inMemory(tokenStorage: storage);
      addTearDown(cache.close);

      await cache.replaceDevices(
        [
          CachedDevicesCompanion.insert(
            id: 'DEV-99',
            name: 'Test Sensor',
            status: 'online',
          ),
        ],
        syncedAt: DateTime(2026, 12, 26, 20, 30),
      );

      final authRepo = AuthRepositoryLocal(
        tokenStorage: storage,
        encryptedCacheService: cache,
      );
      await authRepo.login(email: 'client@example.com', password: 'secret');
      expect(authRepo.isAuthenticated, isTrue);

      await authRepo.clearSession();

      expect(authRepo.isAuthenticated, isFalse);
      expect(cache.isOpen, isFalse);
      expect(storage.accessToken, isNull);
      expect(storage.databaseKey, isNull);
      expect(await cache.getCachedDevices(), isEmpty);
      expect(await cache.getLastSyncedAt(), isNull);
    });
  });
}
