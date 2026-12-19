import 'package:dpop_flutter/dpop_flutter.dart';

/// Stateless wrapper around `dpop_flutter` handling ES256 key pair lifecycle
/// in secure hardware-backed storage and RFC 9449 DPoP proof signing.
class DpopCryptoService {
  DpopCryptoService({DpopKeyStore? keyStore, DpopClient? client})
    : _keyStore = keyStore ?? SecureDpopKeyStore(storageKey: _storageKey),
      _client =
          client ??
          DpopClient(
            keyStore: keyStore ?? SecureDpopKeyStore(storageKey: _storageKey),
          );

  static const String _storageKey = 'iot_companion.dpop_key_pair';

  final DpopKeyStore _keyStore;
  final DpopClient _client;
  bool _initialized = false;

  /// Underlying [DpopClient] instance for `DpopInterceptor` integration.
  DpopClient get client => _client;

  /// Loads the persisted ES256 key pair or generates one on first run.
  Future<void> initialize() async {
    if (_initialized) return;
    await _client.initialize();
    _initialized = true;
  }

  /// Generates `Authorization: DPoP <token>` (when [accessToken] is provided)
  /// and `DPoP: <proof>` headers for the given HTTP [method] and [uri].
  Future<Map<String, String>> createHeaders({
    required String method,
    required Uri uri,
    String? accessToken,
  }) async {
    await initialize();
    return _client.createHeaders(
      method: method,
      uri: uri,
      accessToken: accessToken,
    );
  }

  /// Computes the RFC 7638 JWK SHA-256 thumbprint (`jkt`) of the active key.
  Future<String> getJwkThumbprint() async {
    await initialize();
    return _client.getJwkThumbprint();
  }

  /// Records a `DPoP-Nonce` challenge returned by the server for [uri]'s origin.
  Future<void> handleNonceChallenge(Uri uri, String nonce) {
    return _client.handleNonceChallenge(uri, nonce);
  }

  /// Deletes the stored DPoP key pair (called on explicit logout or revocation)
  /// so the next login binds to a brand-new device key.
  Future<void> deleteKeyPair() async {
    await _keyStore.delete();
    _initialized = false;
  }
}
