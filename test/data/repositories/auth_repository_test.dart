import 'package:flutter_test/flutter_test.dart';
import 'package:iot_mompanion_mobile/data/repositories/auth_repository.dart';
import 'package:iot_mompanion_mobile/data/repositories/auth_repository_local.dart';
import 'package:iot_mompanion_mobile/data/repositories/auth_repository_remote.dart';
import 'package:iot_mompanion_mobile/data/services/http_api_client.dart';
import 'package:iot_mompanion_mobile/domain/models/user.dart';
import 'package:iot_mompanion_mobile/utils/result.dart';

import '../../test_helpers.dart';

void main() {
  group('AuthRepositoryRemote', () {
    test(
      'completes Operator login with MFA challenge and fetches /me',
      () async {
        final storage = InMemoryTokenStorage();
        final keyStore = SpyDpopKeyStore();
        final dpop = createTestDpopService(keyStore: keyStore);
        await dpop.initialize();

        final client = HttpApiClient(
          baseUrl: 'https://iot.example.ts.net',
          tokenStorage: storage,
          dpopService: dpop,
          httpClientAdapter: FakeHttpClientAdapter((options) async {
            switch (options.path) {
              case '/api/auth/login':
                return jsonResponse({
                  'mfaRequired': true,
                  'mfaChallengeId': 'challenge-123',
                });
              case '/api/auth/mfa/verify':
                expect(options.data, {
                  'challengeId': 'challenge-123',
                  'code': '123456',
                });
                return jsonResponse({
                  'accessToken': 'opaque-nested-jwt',
                  'refreshToken': 'refresh-token-1',
                });
              case '/api/auth/me':
                return jsonResponse({
                  'id': 'u-1',
                  'email': 'm.dupont@iot-platform.com',
                  'fullName': 'Marie Dupont',
                  'role': 'operator',
                  'mfaEnabled': true,
                  'isReadOnly': false,
                });
              case '/api/auth/logout':
                return jsonResponse({'ok': true});
              default:
                return jsonResponse({'message': 'Not found'}, statusCode: 404);
            }
          }),
        );

        final repo = AuthRepositoryRemote(
          authDio: client.authDio,
          apiDio: client.dio,
          tokenStorage: storage,
          dpopService: dpop,
        );

        final loginResult = await repo.login(
          email: 'm.dupont@iot-platform.com',
          password: 'secret',
        );
        expect(loginResult, isA<Ok<AuthStatus>>());
        expect((loginResult as Ok<AuthStatus>).value, AuthStatus.mfaRequired);
        expect(repo.isMfaRequired, isTrue);
        expect(repo.isAuthenticated, isFalse);

        final mfaResult = await repo.verifyMfa(code: '123456');
        expect(mfaResult, isA<Ok<User>>());
        final user = (mfaResult as Ok<User>).value;
        expect(user.role, UserRole.operator);
        expect(user.fullName, 'Marie Dupont');
        expect(repo.isAuthenticated, isTrue);
        expect(storage.accessToken, 'opaque-nested-jwt');
        expect(storage.refreshToken, 'refresh-token-1');

        await repo.logout();
        expect(repo.isAuthenticated, isFalse);
        expect(repo.currentUser, isNull);
        expect(storage.accessToken, isNull);
        expect(storage.refreshToken, isNull);
        expect(keyStore.deleteCalls, 1);
      },
    );

    test('clearSession purges tokens, DPoP key, and resets state to unauthenticated', () async {
      final storage = InMemoryTokenStorage(
        accessToken: 'active-jwt',
        refreshToken: 'active-refresh',
      );
      final keyStore = SpyDpopKeyStore();
      final dpop = createTestDpopService(keyStore: keyStore);
      await dpop.initialize();

      final client = HttpApiClient(
        baseUrl: 'https://iot.example.ts.net',
        tokenStorage: storage,
        dpopService: dpop,
        httpClientAdapter: FakeHttpClientAdapter((options) async {
          return jsonResponse({
            'id': 'u-2',
            'email': 'client@example.com',
            'fullName': 'Pierre Martin',
            'role': 'client',
            'mfaEnabled': false,
          });
        }),
      );

      final repo = AuthRepositoryRemote(
        authDio: client.authDio,
        apiDio: client.dio,
        tokenStorage: storage,
        dpopService: dpop,
      );

      await repo.restoreSession();
      expect(repo.isAuthenticated, isTrue);
      expect(repo.currentUser, isNotNull);

      var notified = false;
      repo.addListener(() => notified = true);

      await repo.clearSession();

      expect(repo.isAuthenticated, isFalse);
      expect(repo.status, AuthStatus.unauthenticated);
      expect(repo.currentUser, isNull);
      expect(repo.pendingMfaChallengeId, isNull);
      expect(repo.pendingEmail, isNull);
      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
      expect(storage.clearCalls, 1);
      expect(keyStore.deleteCalls, 1);
      expect(notified, isTrue);
    });

    test(
      'rejects Operator login when backend unexpectedly skips MFA',
      () async {
        final storage = InMemoryTokenStorage();
        final dpop = createTestDpopService();
        await dpop.initialize();

        final client = HttpApiClient(
          baseUrl: 'https://iot.example.ts.net',
          tokenStorage: storage,
          dpopService: dpop,
          httpClientAdapter: FakeHttpClientAdapter((options) async {
            if (options.path == '/api/auth/login') {
              return jsonResponse({
                'mfaRequired': false,
                'accessToken': 'opaque-jwt',
                'refreshToken': 'refresh-1',
              });
            }
            return jsonResponse({
              'id': 'u-1',
              'email': 'op@iot.com',
              'fullName': 'Op',
              'role': 'operator',
              'mfaEnabled': false,
            });
          }),
        );

        final repo = AuthRepositoryRemote(
          authDio: client.authDio,
          apiDio: client.dio,
          tokenStorage: storage,
          dpopService: dpop,
        );

        final result = await repo.login(
          email: 'op@iot.com',
          password: 'secret',
        );
        expect(result, isA<Error<AuthStatus>>());
        expect(repo.isAuthenticated, isFalse);
        expect(storage.accessToken, isNull);
      },
    );

    test('allows Client direct login without MFA', () async {
      final storage = InMemoryTokenStorage();
      final dpop = createTestDpopService();
      await dpop.initialize();

      final client = HttpApiClient(
        baseUrl: 'https://iot.example.ts.net',
        tokenStorage: storage,
        dpopService: dpop,
        httpClientAdapter: FakeHttpClientAdapter((options) async {
          if (options.path == '/api/auth/login') {
            return jsonResponse({
              'accessToken': 'client-jwt',
              'refreshToken': 'client-refresh',
            });
          }
          return jsonResponse({
            'id': 'u-2',
            'email': 'client@example.com',
            'fullName': 'Pierre Martin',
            'role': 'client',
            'mfaEnabled': false,
          });
        }),
      );

      final repo = AuthRepositoryRemote(
        authDio: client.authDio,
        apiDio: client.dio,
        tokenStorage: storage,
        dpopService: dpop,
      );

      final result = await repo.login(
        email: 'client@example.com',
        password: 'secret',
      );
      expect(result, isA<Ok<AuthStatus>>());
      expect((result as Ok<AuthStatus>).value, AuthStatus.authenticated);
      expect(repo.currentUser?.role, UserRole.client);
    });

    test('returns localized error on 401 invalid credentials', () async {
      final storage = InMemoryTokenStorage();
      final dpop = createTestDpopService();
      await dpop.initialize();

      final client = HttpApiClient(
        baseUrl: 'https://iot.example.ts.net',
        tokenStorage: storage,
        dpopService: dpop,
        httpClientAdapter: FakeHttpClientAdapter((options) async {
          return jsonResponse({}, statusCode: 401);
        }),
      );

      final repo = AuthRepositoryRemote(
        authDio: client.authDio,
        apiDio: client.dio,
        tokenStorage: storage,
        dpopService: dpop,
      );

      final result = await repo.login(
        email: 'wrong@example.com',
        password: 'bad',
      );
      expect(result, isA<Error<AuthStatus>>());
      expect(
        (result as Error<AuthStatus>).error.toString(),
        contains('Identifiants incorrects'),
      );
    });
  });

  group('AuthRepositoryLocal', () {
    test(
      'simulates Operator MFA flow, invalid code, and clearSession()',
      () async {
        final storage = InMemoryTokenStorage();
        final repo = AuthRepositoryLocal(tokenStorage: storage);

        final loginResult = await repo.login(
          email: 'm.dupont@iot-platform.com',
          password: 'password123',
        );
        expect(loginResult, isA<Ok<AuthStatus>>());
        expect((loginResult as Ok<AuthStatus>).value, AuthStatus.mfaRequired);
        expect(repo.isMfaRequired, isTrue);

        final badMfa = await repo.verifyMfa(code: '000000');
        expect(badMfa, isA<Error<User>>());
        expect(repo.isAuthenticated, isFalse);

        final okMfa = await repo.verifyMfa(code: '123456');
        expect(okMfa, isA<Ok<User>>());
        expect(repo.isAuthenticated, isTrue);
        expect(repo.currentUser?.role, UserRole.operator);
        expect(storage.accessToken, isNotNull);

        await repo.clearSession();
        expect(repo.isAuthenticated, isFalse);
        expect(repo.currentUser, isNull);
        expect(storage.accessToken, isNull);
        expect(storage.clearCalls, 1);
      },
    );

    test('simulates direct Client login and rejects bad password', () async {
      final repo = AuthRepositoryLocal();

      final fail = await repo.login(
        email: 'client@example.com',
        password: 'wrong',
      );
      expect(fail, isA<Error<AuthStatus>>());

      final ok = await repo.login(
        email: 'client@example.com',
        password: 'password123',
      );
      expect(ok, isA<Ok<AuthStatus>>());
      expect((ok as Ok<AuthStatus>).value, AuthStatus.authenticated);
      expect(repo.currentUser?.role, UserRole.client);
    });
  });
}
