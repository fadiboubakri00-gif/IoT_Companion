import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:iot_mompanion_mobile/data/repositories/auth_repository_local.dart';
import 'package:iot_mompanion_mobile/data/services/local/app_database.dart';
import 'package:iot_mompanion_mobile/data/services/local/encrypted_cache_service.dart';
import 'package:iot_mompanion_mobile/data/services/secure_storage_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'encrypted sqlite3mc cache wipes db files and reopens cleanly after clearSession()',
    (tester) async {
      final storage = SecureStorageService();
      final dbFile = await AppDatabase.resolveDatabaseFile();
      final cache = EncryptedCacheService.encrypted(
        tokenStorage: storage,
        databaseFile: dbFile,
      );
      addTearDown(cache.close);

      // Clean slate before test.
      await cache.clearAll();

      final syncedAt = DateTime.now();
      await cache.replaceDevices(
        [
          CachedDevicesCompanion.insert(
            id: 'DEV-INT-01',
            name: 'Capteur Intégration',
            status: 'online',
            batteryLevel: const Value(91),
            groupName: const Value('Serre Nord'),
          ),
        ],
        syncedAt: syncedAt,
      );

      expect(await dbFile.exists(), isTrue);
      final rows = await cache.getCachedDevices();
      expect(rows.length, 1);
      expect(rows.first.id, 'DEV-INT-01');
      expect(await cache.getLastSyncedAt(), isNotNull);

      final authRepo = AuthRepositoryLocal(
        tokenStorage: storage,
        encryptedCacheService: cache,
      );
      await authRepo.login(email: 'client@example.com', password: 'password');
      await authRepo.clearSession();

      expect(authRepo.isAuthenticated, isFalse);
      expect(cache.isOpen, isFalse);
      expect(await storage.readAccessToken(), isNull);
      expect(await dbFile.exists(), isFalse);
      expect(await File('${dbFile.path}-wal').exists(), isFalse);
      expect(await File('${dbFile.path}-shm').exists(), isFalse);

      // Re-opening after clearSession() must create a fresh encrypted DB with
      // a new key without throwing SqliteException(26).
      expect(await cache.getCachedDevices(), isEmpty);
      await cache.replaceDevices(
        [
          CachedDevicesCompanion.insert(
            id: 'DEV-INT-02',
            name: 'Nouveau Capteur',
            status: 'online',
          ),
        ],
        syncedAt: DateTime.now(),
      );
      final reloaded = await cache.getCachedDevices();
      expect(reloaded.single.id, 'DEV-INT-02');
      await cache.clearAll();
    },
  );
}
