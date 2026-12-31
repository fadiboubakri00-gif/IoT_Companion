import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

part 'app_database.g.dart';

/// Cached IoT device snapshot persisted in the encrypted local database.
class CachedDevices extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get status => text()(); // 'online' | 'offline'
  IntColumn get batteryLevel => integer().nullable()();
  TextColumn get groupName => text().nullable()();
  TextColumn get lastReading => text().nullable()();
  DateTimeColumn get lastSeenAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Tracks the last successful synchronization timestamp per logical cache key.
class SyncMetadata extends Table {
  TextColumn get key => text()();
  DateTimeColumn get lastSyncedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Encrypted local Drift database backed by SQLite3MultipleCiphers (`sqlite3mc`).
@DriftDatabase(tables: [CachedDevices, SyncMetadata])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  static const String dbFileName = 'iot_companion_cache.db';

  @override
  int get schemaVersion => 1;

  /// Resolves the on-disk location of the encrypted cache database file.
  static Future<File> resolveDatabaseFile({Directory? directory}) async {
    final dir = directory ?? await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, dbFileName));
  }

  /// Opens the on-disk encrypted database file using the key returned by
  /// [getKey] (sourced from `SecureStorageService`).
  static QueryExecutor openEncrypted(
    Future<String> Function() getKey, {
    File? databaseFile,
  }) {
    return LazyDatabase(() async {
      final file = databaseFile ?? await resolveDatabaseFile();
      final key = await getKey();
      final escapedKey = key.replaceAll("'", "''");

      return NativeDatabase.createInBackground(
        file,
        setup: _createSetup(escapedKey),
      );
    });
  }

  /// Creates an isolate-sendable setup callback capturing only [escapedKey]
  /// (never `getKey`, `SecureStorageService`, or its `_lock` future).
  static void Function(Database rawDb) _createSetup(String escapedKey) {
    return (rawDb) {
      assert(
        rawDb.select('PRAGMA cipher;').isNotEmpty,
        'SQLite3MultipleCiphers is not loaded — check pubspec.yaml hooks.',
      );
      rawDb.execute("PRAGMA key = '$escapedKey';");
    };
  }

  /// Opens an in-memory database intended for unit and widget tests.
  static AppDatabase inMemory() => AppDatabase(NativeDatabase.memory());
}
