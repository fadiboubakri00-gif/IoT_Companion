import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:dpop_flutter/dpop_flutter.dart';
import 'package:dpop_flutter_dio/dpop_flutter_dio.dart';
import 'package:flutter/foundation.dart';

import '../model/auth_dto.dart';
import 'dpop_crypto_service.dart';
import 'secure_storage_service.dart';

/// Exception thrown when a request attempts to use cleartext HTTP instead of HTTPS.
class InsecureTransportException implements Exception {
  const InsecureTransportException(this.message);

  final String message;

  @override
  String toString() => 'InsecureTransportException: $message';
}

/// Callback invoked when session refresh fails (401 / reuse detected / revoked).
typedef SessionExpiredCallback = Future<void> Function();

/// Adapter providing the current opaque access token to [DpopInterceptor].
class _StorageAccessTokenProvider implements AccessTokenProvider {
  const _StorageAccessTokenProvider(this._tokenStorage);

  final TokenStorage _tokenStorage;

  @override
  Future<String?> getAccessToken() => _tokenStorage.readAccessToken();
}

/// Configures the application's [Dio] HTTP client with:
/// - Strict HTTPS-only enforcement (blocks cleartext HTTP)
/// - TLS 1.2+ with optional `ISRG Root X1` Certificate Pinning via BoringSSL
/// - RFC 9449 DPoP proof signing & nonce retry (`DpopInterceptor`)
/// - Serialized `401` token rotation (`QueuedInterceptor`) to prevent reuse alerts
class HttpApiClient {
  HttpApiClient({
    required String baseUrl,
    required this._tokenStorage,
    required this._dpopService,
    this._onSessionExpired,
    Uint8List? pinnedRootCertBytes,
    HttpClientAdapter? httpClientAdapter,
    bool allowInsecureForTesting = false,
  }) : _allowInsecureForTesting = allowInsecureForTesting {
    final uri = Uri.parse(baseUrl);
    if (!allowInsecureForTesting && uri.scheme.toLowerCase() != 'https') {
      throw InsecureTransportException(
        'API baseUrl must use HTTPS (got "${uri.scheme}").',
      );
    }

    final adapter =
        httpClientAdapter ??
        (kIsWeb ? null : _createPinnedAdapter(pinnedRootCertBytes));

    final baseOptions = BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );

    // Dedicated client for token refresh (no TokenRefreshInterceptor to avoid loops).
    _refreshDio = Dio(baseOptions);
    if (adapter != null) {
      _refreshDio.httpClientAdapter = adapter;
    }
    _refreshDio.interceptors.add(
      _HttpsOnlyInterceptor(_allowInsecureForTesting),
    );
    _refreshDio.interceptors.add(
      DpopInterceptor(dpop: _dpopService.client, dio: _refreshDio),
    );

    // Primary API client.
    dio = Dio(baseOptions);
    if (adapter != null) {
      dio.httpClientAdapter = adapter;
    }
    dio.interceptors.add(_HttpsOnlyInterceptor(_allowInsecureForTesting));
    dio.interceptors.add(_TrackAccessTokenInterceptor(_tokenStorage));
    dio.interceptors.add(
      DpopInterceptor(
        dpop: _dpopService.client,
        dio: dio,
        tokenProvider: _StorageAccessTokenProvider(_tokenStorage),
      ),
    );
    dio.interceptors.add(
      TokenRefreshInterceptor(
        dio: dio,
        refreshDio: _refreshDio,
        tokenStorage: _tokenStorage,
        onSessionExpired: _onSessionExpired,
      ),
    );
  }

  static const String refreshEndpoint = '/api/auth/refresh';

  /// Primary authenticated [Dio] instance.
  late final Dio dio;

  /// Dedicated unauthenticated/refresh [Dio] instance (still DPoP-signed & pinned).
  late final Dio _refreshDio;

  final TokenStorage _tokenStorage;
  final DpopCryptoService _dpopService;
  final SessionExpiredCallback? _onSessionExpired;
  final bool _allowInsecureForTesting;

  /// Exposed for unit testing or specialized unauthenticated DPoP calls.
  Dio get authDio => _refreshDio;

  /// Builds an [IOHttpClientAdapter] pinning exclusively to [pinnedRootCertBytes]
  /// (e.g., Let's Encrypt `ISRG Root X1` PEM) when supplied.
  static IOHttpClientAdapter _createPinnedAdapter(
    Uint8List? pinnedRootCertBytes,
  ) {
    return IOHttpClientAdapter(
      createHttpClient: () {
        final context = pinnedRootCertBytes != null
            ? (SecurityContext(withTrustedRoots: false)
                ..setTrustedCertificatesBytes(pinnedRootCertBytes))
            : SecurityContext(withTrustedRoots: true);

        final client = HttpClient(context: context);
        // Reject any untrusted or mismatched certificate unconditionally.
        client.badCertificateCallback = (_, _, _) => false;
        return client;
      },
    );
  }
}

/// Blocks any outgoing cleartext HTTP request before it leaves the device.
class _HttpsOnlyInterceptor extends Interceptor {
  _HttpsOnlyInterceptor(this._allowInsecureForTesting);

  final bool _allowInsecureForTesting;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!_allowInsecureForTesting &&
        options.uri.scheme.toLowerCase() != 'https') {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badCertificate,
          error: InsecureTransportException(
            'Blocked cleartext request to ${options.uri}',
          ),
        ),
      );
      return;
    }
    handler.next(options);
  }
}

/// Records which access token was active when a request started so
/// [TokenRefreshInterceptor] can detect if another queued request already
/// rotated the token before retrying.
class _TrackAccessTokenInterceptor extends Interceptor {
  _TrackAccessTokenInterceptor(this._tokenStorage);

  final TokenStorage _tokenStorage;
  static const String tokenUsedExtraKey = 'iot_companion.access_token_used';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.extra[tokenUsedExtraKey] = await _tokenStorage.readAccessToken();
    handler.next(options);
  }
}

/// Serializes concurrent `401` responses using Dio's [QueuedInterceptor] so
/// only a single refresh-token rotation request is sent to the backend.
class TokenRefreshInterceptor extends QueuedInterceptor {
  TokenRefreshInterceptor({
    required this._dio,
    required this._refreshDio,
    required this._tokenStorage,
    this._onSessionExpired,
  });

  final Dio _dio;
  final Dio _refreshDio;
  final TokenStorage _tokenStorage;
  final SessionExpiredCallback? _onSessionExpired;

  static const String _retriedAfterRefreshKey =
      'iot_companion.retried_after_refresh';

  static const Set<String> _excludedPaths = {
    '/api/auth/login',
    '/api/auth/mfa/verify',
    '/api/auth/refresh',
  };

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final options = err.requestOptions;
    final alreadyRetried = options.extra[_retriedAfterRefreshKey] == true;
    final hasNonceChallenge = err.response?.headers.value('dpop-nonce') != null;
    final isExcluded = _excludedPaths.any((p) => options.path.endsWith(p));

    if (statusCode != 401 ||
        alreadyRetried ||
        hasNonceChallenge ||
        isExcluded ||
        options.data is Stream) {
      handler.next(err);
      return;
    }

    final tokenUsed =
        options.extra[_TrackAccessTokenInterceptor.tokenUsedExtraKey]
            as String?;
    final currentAccessToken = await _tokenStorage.readAccessToken();

    // Another queued 401 already rotated the token while we were waiting:
    // retry directly with the new token instead of triggering a second refresh.
    if (currentAccessToken != null &&
        currentAccessToken.isNotEmpty &&
        currentAccessToken != tokenUsed) {
      await _retryRequest(options, handler);
      return;
    }

    final refreshToken = await _tokenStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _handleSessionFailure();
      handler.next(err);
      return;
    }

    try {
      final response = await _refreshDio.post<Map<String, dynamic>>(
        HttpApiClient.refreshEndpoint,
        data: RefreshTokenRequestDto(refreshToken: refreshToken).toJson(),
      );

      final data = response.data;
      if (data == null) {
        throw const FormatException('Empty response from refresh endpoint.');
      }

      final tokenPair = TokenPairDto.fromJson(data);
      await _tokenStorage.saveTokenPair(
        accessToken: tokenPair.accessToken,
        refreshToken: tokenPair.refreshToken,
      );

      await _retryRequest(options, handler);
    } on DioException {
      await _handleSessionFailure();
      handler.next(err);
    } on FormatException {
      await _handleSessionFailure();
      handler.next(err);
    }
  }

  Future<void> _retryRequest(
    RequestOptions original,
    ErrorInterceptorHandler handler,
  ) async {
    try {
      final retryOptions = original.copyWith(
        extra: {...original.extra, _retriedAfterRefreshKey: true},
      );
      final response = await _dio.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<void> _handleSessionFailure() async {
    await _tokenStorage.clearTokens();
    if (_onSessionExpired != null) {
      await _onSessionExpired();
    }
  }
}
