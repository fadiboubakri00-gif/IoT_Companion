import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_mompanion_mobile/data/services/http_api_client.dart';

import '../../test_helpers.dart';

void main() {
  group('HttpApiClient', () {
    test('rejects cleartext HTTP baseUrl', () {
      expect(
        () => HttpApiClient(
          baseUrl: 'http://insecure.example.com',
          tokenStorage: InMemoryTokenStorage(),
          dpopService: createTestDpopService(),
        ),
        throwsA(isA<InsecureTransportException>()),
      );
    });

    test('attaches DPoP Authorization and proof headers on requests', () async {
      final storage = InMemoryTokenStorage(
        accessToken: 'opaque-nested-jwt-1',
        refreshToken: 'refresh-1',
      );
      final dpop = createTestDpopService();
      await dpop.initialize();

      Map<String, dynamic>? capturedHeaders;
      final client = HttpApiClient(
        baseUrl: 'https://iot.example.ts.net',
        tokenStorage: storage,
        dpopService: dpop,
        httpClientAdapter: FakeHttpClientAdapter((options) async {
          capturedHeaders = options.headers;
          return jsonResponse({'ok': true});
        }),
      );

      await client.dio.get<Map<String, dynamic>>('/api/auth/me');

      expect(capturedHeaders?['Authorization'], 'DPoP opaque-nested-jwt-1');
      expect(capturedHeaders?['DPoP'], isA<String>());
      expect((capturedHeaders?['DPoP'] as String).split('.').length, 3);
    });

    test(
      'serializes concurrent 401 responses into a single token rotation',
      () async {
        final storage = InMemoryTokenStorage(
          accessToken: 'expired-jwt',
          refreshToken: 'refresh-v1',
        );
        final dpop = createTestDpopService();
        await dpop.initialize();

        var refreshCalls = 0;
        var sessionExpiredCalled = false;

        final client = HttpApiClient(
          baseUrl: 'https://iot.example.ts.net',
          tokenStorage: storage,
          dpopService: dpop,
          onSessionExpired: () async {
            sessionExpiredCalled = true;
          },
          httpClientAdapter: FakeHttpClientAdapter((options) async {
            if (options.path == '/api/auth/refresh') {
              refreshCalls++;
              await Future<void>.delayed(const Duration(milliseconds: 25));
              expect(options.data, {'refreshToken': 'refresh-v1'});
              return jsonResponse({
                'accessToken': 'fresh-jwt',
                'refreshToken': 'refresh-v2',
                'expiresInSeconds': 900,
              });
            }

            final auth = options.headers['Authorization'] as String?;
            if (auth == 'DPoP fresh-jwt') {
              return jsonResponse({'path': options.path, 'ok': true});
            }
            return jsonResponse({'message': 'Expired'}, statusCode: 401);
          }),
        );

        final responses = await Future.wait([
          client.dio.get<Map<String, dynamic>>('/api/devices'),
          client.dio.get<Map<String, dynamic>>('/api/alerts'),
          client.dio.get<Map<String, dynamic>>('/api/auth/me'),
        ]);

        expect(refreshCalls, 1);
        expect(sessionExpiredCalled, isFalse);
        expect(storage.accessToken, 'fresh-jwt');
        expect(storage.refreshToken, 'refresh-v2');
        expect(responses.every((r) => r.statusCode == 200), isTrue);
      },
    );

    test(
      'clears tokens and triggers onSessionExpired when refresh returns 401',
      () async {
        final storage = InMemoryTokenStorage(
          accessToken: 'expired-jwt',
          refreshToken: 'revoked-refresh',
        );
        final dpop = createTestDpopService();
        await dpop.initialize();

        var sessionExpiredCalls = 0;

        final client = HttpApiClient(
          baseUrl: 'https://iot.example.ts.net',
          tokenStorage: storage,
          dpopService: dpop,
          onSessionExpired: () async {
            sessionExpiredCalls++;
          },
          httpClientAdapter: FakeHttpClientAdapter((options) async {
            return jsonResponse({'message': 'Revoked'}, statusCode: 401);
          }),
        );

        await expectLater(
          client.dio.get<Map<String, dynamic>>('/api/auth/me'),
          throwsA(isA<DioException>()),
        );

        expect(storage.accessToken, isNull);
        expect(storage.refreshToken, isNull);
        expect(storage.clearCalls, 1);
        expect(sessionExpiredCalls, 1);
      },
    );
  });
}
