import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dpop_flutter/dpop_flutter.dart';
import 'package:dpop_flutter/testing.dart';
import 'package:iot_mompanion_mobile/data/services/dpop_crypto_service.dart';
import 'package:iot_mompanion_mobile/data/services/secure_storage_service.dart';

/// In-memory TokenStorage fake for unit tests.
class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage({this.accessToken, this.refreshToken, this.databaseKey});

  String? accessToken;
  String? refreshToken;
  String? databaseKey;
  int clearCalls = 0;
  int saveCalls = 0;
  int deleteDbKeyCalls = 0;

  @override
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<void> saveTokenPair({
    required String accessToken,
    required String refreshToken,
  }) async {
    saveCalls++;
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<void> clearTokens() async {
    clearCalls++;
    accessToken = null;
    refreshToken = null;
  }

  @override
  Future<String> getOrCreateDatabaseKey() async {
    databaseKey ??= 'in-memory-test-db-key-32-bytes-0000';
    return databaseKey!;
  }

  @override
  Future<void> deleteDatabaseKey() async {
    deleteDbKeyCalls++;
    databaseKey = null;
  }
}

/// Tracking wrapper around [InMemoryDpopKeyStore] so tests can verify deletion.
class SpyDpopKeyStore implements DpopKeyStore {
  final InMemoryDpopKeyStore _inner = InMemoryDpopKeyStore();
  int deleteCalls = 0;

  @override
  Future<DpopKeyPair?> load() => _inner.load();

  @override
  Future<void> save(DpopKeyPair keyPair) => _inner.save(keyPair);

  @override
  Future<void> delete() async {
    deleteCalls++;
    await _inner.delete();
  }
}

/// Creates a [DpopCryptoService] backed by an in-memory key store.
DpopCryptoService createTestDpopService({DpopKeyStore? keyStore}) {
  final store = keyStore ?? InMemoryDpopKeyStore();
  return DpopCryptoService(
    keyStore: store,
    client: DpopClient(keyStore: store),
  );
}

typedef RequestHandler = Future<ResponseBody> Function(RequestOptions options);

/// Programmable Dio [HttpClientAdapter] for deterministic network tests.
class FakeHttpClientAdapter implements HttpClientAdapter {
  FakeHttpClientAdapter(this._handler);

  final RequestHandler _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options);

  @override
  void close({bool force = false}) {}
}

/// Builds a JSON [ResponseBody] with the given [statusCode] and [body].
ResponseBody jsonResponse(
  Object body, {
  int statusCode = 200,
  Map<String, List<String>>? headers,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      ...?headers,
    },
  );
}
