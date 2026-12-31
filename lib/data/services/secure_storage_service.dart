import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction over secure key/value storage for opaque Nested JWT access tokens,
/// rotating refresh tokens, and the local encrypted cache database key.
abstract interface class TokenStorage {
  Future<String?> readAccessToken();
  Future<String?> readRefreshToken();

  /// Atomically replaces both the access token and the refresh token.
  Future<void> saveTokenPair({
    required String accessToken,
    required String refreshToken,
  });

  /// Deletes all stored tokens.
  Future<void> clearTokens();

  /// Reads the local database encryption key or generates and stores a random
  /// 256-bit (32-byte) key on first launch.
  Future<String> getOrCreateDatabaseKey();

  /// Deletes the local database encryption key.
  Future<void> deleteDatabaseKey();
}

/// Hardware-backed secure storage implementation using `flutter_secure_storage`
/// (Android Keystore AES-GCM/RSA-OAEP, iOS Keychain).
class SecureStorageService implements TokenStorage {
  SecureStorageService({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  static const String _accessTokenKey = 'iot_companion.access_token';
  static const String _refreshTokenKey = 'iot_companion.refresh_token';
  static const String _dbKeyStorageKey = 'encrypted_cache_db_key';

  final FlutterSecureStorage _storage;
  Future<void> _lock = Future<void>.value();

  @override
  Future<String?> readAccessToken() =>
      _synchronized(() => _storage.read(key: _accessTokenKey));

  @override
  Future<String?> readRefreshToken() =>
      _synchronized(() => _storage.read(key: _refreshTokenKey));

  @override
  Future<void> saveTokenPair({
    required String accessToken,
    required String refreshToken,
  }) => _synchronized(() async {
    final previousAccess = await _storage.read(key: _accessTokenKey);
    final previousRefresh = await _storage.read(key: _refreshTokenKey);
    try {
      await _storage.write(key: _accessTokenKey, value: accessToken);
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    } catch (_) {
      // Best-effort rollback so access & refresh tokens never stay mismatched.
      if (previousAccess != null) {
        await _storage.write(key: _accessTokenKey, value: previousAccess);
      } else {
        await _storage.delete(key: _accessTokenKey);
      }
      if (previousRefresh != null) {
        await _storage.write(key: _refreshTokenKey, value: previousRefresh);
      } else {
        await _storage.delete(key: _refreshTokenKey);
      }
      rethrow;
    }
  });

  @override
  Future<void> clearTokens() => _synchronized(() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
  });

  @override
  Future<String> getOrCreateDatabaseKey() => _synchronized(() async {
    final existing = await _storage.read(key: _dbKeyStorageKey);
    if (existing != null && existing.isNotEmpty) return existing;

    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final key = base64UrlEncode(bytes);
    await _storage.write(key: _dbKeyStorageKey, value: key);
    return key;
  });

  @override
  Future<void> deleteDatabaseKey() =>
      _synchronized(() => _storage.delete(key: _dbKeyStorageKey));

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
