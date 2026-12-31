import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';

import '../secure_storage_service.dart';
import 'app_database.dart';

/// Owns a lazily opened [AppDatabase] instance and encapsulates encrypted
/// offline cache read/write operations plus a complete Zero Trust wipe on
/// logout or `401` session revocation.
///
/// During [clearAll], the open database connection is closed, the `.db` file
/// (along with SQLite `-wal`, `-shm`, and `-journal` sidecar files) is deleted
/// from disk, and the encryption key is removed from [TokenStorage]. The next
/// read or write lazily opens a brand-new encrypted database with a fresh key,
/// preventing `SqliteException(26): file is not a database`.
class EncryptedCacheService {
  EncryptedCacheService({
    required this._tokenStorage,
    AppDatabase Function()? databaseFactory,
    Future<File?> Function()? databaseFileResolver,
  }) : _databaseFactory =
           databaseFactory ??
           (() => AppDatabase(
             AppDatabase.openEncrypted(_tokenStorage.getOrCreateDatabaseKey),
           )),
       _databaseFileResolver =
           databaseFileResolver ?? AppDatabase.resolveDatabaseFile;

  /// Creates a service backed by the on-disk encrypted `sqlite3mc` database.
  factory EncryptedCacheService.encrypted({
    required TokenStorage tokenStorage,
    File? databaseFile,
  }) {
    return EncryptedCacheService(
      tokenStorage: tokenStorage,
      databaseFactory: () => AppDatabase(
        AppDatabase.openEncrypted(
          tokenStorage.getOrCreateDatabaseKey,
          databaseFile: databaseFile,
        ),
      ),
      databaseFileResolver: () async =>
          databaseFile ?? await AppDatabase.resolveDatabaseFile(),
    );
  }

  /// Creates a service backed by fresh in-memory databases (for tests).
  factory EncryptedCacheService.inMemory({
    required TokenStorage tokenStorage,
  }) {
    return EncryptedCacheService(
      tokenStorage: tokenStorage,
      databaseFactory: AppDatabase.inMemory,
      databaseFileResolver: () async => null,
    );
  }

  static const String devicesSyncKey = 'devices';
  static const List<String> _sidecarSuffixes = ['-wal', '-shm', '-journal'];

  final TokenStorage _tokenStorage;
  final AppDatabase Function() _databaseFactory;
  final Future<File?> Function() _databaseFileResolver;

  AppDatabase? _db;
  Future<void> _lock = Future<void>.value();

  /// Whether a database connection is currently open in memory.
  bool get isOpen => _db != null;

  AppDatabase _ensureOpen() {
    return _db ??= _databaseFactory();
  }

  /// Replaces the cached device snapshot and records [syncedAt] as the latest
  /// synchronization timestamp in a single transaction.
  Future<void> replaceDevices(
    List<CachedDevicesCompanion> devices, {
    required DateTime syncedAt,
  }) => _synchronized(() async {
    final db = _ensureOpen();
    await db.transaction(() async {
      await db.delete(db.cachedDevices).go();
      if (devices.isNotEmpty) {
        await db.batch((batch) {
          batch.insertAll(
            db.cachedDevices,
            devices,
            mode: InsertMode.insertOrReplace,
          );
        });
      }
      await db
          .into(db.syncMetadata)
          .insertOnConflictUpdate(
            SyncMetadataCompanion.insert(
              key: devicesSyncKey,
              lastSyncedAt: syncedAt,
            ),
          );
    });
  });

  /// Returns all cached device rows sorted by name.
  Future<List<CachedDevice>> getCachedDevices() => _synchronized(() async {
    final db = _ensureOpen();
    return (db.select(
      db.cachedDevices,
    )..orderBy([(t) => OrderingTerm.asc(t.name)])).get();
  });

  /// Returns the latest synchronization timestamp for [key], or `null` if no
  /// snapshot has been stored yet.
  Future<DateTime?> getLastSyncedAt([String key = devicesSyncKey]) =>
      _synchronized(() async {
        final db = _ensureOpen();
        final row = await (db.select(
          db.syncMetadata,
        )..where((t) => t.key.equals(key))).getSingleOrNull();
        return row?.lastSyncedAt;
      });

  /// Closes the open database, deletes the `.db` file and SQLite sidecars
  /// (`-wal`, `-shm`, `-journal`) from disk, and removes the database
  /// encryption key from secure storage.
  ///
  /// The next cache operation lazily opens a fresh encrypted database with a
  /// new key.
  Future<void> clearAll() => _synchronized(() async {
    final current = _db;
    _db = null;
    if (current != null) {
      await current.close();
    }

    final dbFile = await _databaseFileResolver();
    if (dbFile != null) {
      await _deleteIfExists(dbFile);
      for (final suffix in _sidecarSuffixes) {
        await _deleteIfExists(File('${dbFile.path}$suffix'));
      }
    }

    await _tokenStorage.deleteDatabaseKey();
  });

  /// Closes the underlying Drift database connection without deleting data.
  Future<void> close() => _synchronized(() async {
    final current = _db;
    _db = null;
    if (current != null) {
      await current.close();
    }
  });

  Future<void> _deleteIfExists(File file) async {
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<T> _synchronized<T>(Future<T> Function() action) {
    final previous = _lock;
    final completer = Completer<void>();
    _lock = completer.future;
    return previous
        .catchError((_) {})
        .then((_) => action())
        .whenComplete(completer.complete);
  }
}
