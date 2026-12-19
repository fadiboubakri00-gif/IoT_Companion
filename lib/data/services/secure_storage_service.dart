import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction over secure key/value storage for opaque Nested JWT access tokens
/// and rotating refresh tokens.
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
