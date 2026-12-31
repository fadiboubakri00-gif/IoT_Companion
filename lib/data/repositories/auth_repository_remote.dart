import 'package:dio/dio.dart';

import '../../domain/models/user.dart';
import '../../utils/result.dart';
import '../model/auth_dto.dart';
import '../services/dpop_crypto_service.dart';
import '../services/local/encrypted_cache_service.dart';
import '../services/secure_storage_service.dart';
import 'auth_repository.dart';

/// Production [AuthRepository] communicating with the .NET HTTPS API using
/// opaque Nested JWTs and DPoP proof-of-possession (RFC 9449).
class AuthRepositoryRemote extends AuthRepository {
  AuthRepositoryRemote({
    required this._authDio,
    required this._apiDio,
    required this._tokenStorage,
    required this._dpopService,
    this._encryptedCacheService,
  });

  static const String loginEndpoint = '/api/auth/login';
  static const String mfaVerifyEndpoint = '/api/auth/mfa/verify';
  static const String logoutEndpoint = '/api/auth/logout';
  static const String meEndpoint = '/api/auth/me';

  final Dio _authDio;
  final Dio _apiDio;
  final TokenStorage _tokenStorage;
  final DpopCryptoService _dpopService;
  final EncryptedCacheService? _encryptedCacheService;

  AuthStatus _status = AuthStatus.unauthenticated;
  User? _currentUser;
  String? _pendingMfaChallengeId;
  String? _pendingEmail;

  @override
  AuthStatus get status => _status;

  @override
  User? get currentUser => _currentUser;

  @override
  String? get pendingMfaChallengeId => _pendingMfaChallengeId;

  @override
  String? get pendingEmail => _pendingEmail;

  @override
  Future<Result<AuthStatus>> restoreSession() async {
    try {
      await _dpopService.initialize();
      final accessToken = await _tokenStorage.readAccessToken();
      final refreshToken = await _tokenStorage.readRefreshToken();
      if (accessToken == null ||
          accessToken.isEmpty ||
          refreshToken == null ||
          refreshToken.isEmpty) {
        await clearSession(deleteDpopKey: false);
        return const Result.ok(AuthStatus.unauthenticated);
      }

      final meResult = await fetchCurrentUser();
      switch (meResult) {
        case Ok<User>():
          _status = AuthStatus.authenticated;
          notifyListeners();
          return const Result.ok(AuthStatus.authenticated);
        case Error<User>(:final error):
          await clearSession();
          return Result.error(error);
      }
    } on Exception catch (e) {
      await clearSession();
      return Result.error(e);
    }
  }

  @override
  Future<Result<AuthStatus>> login({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      return const Result.error(
        AuthException(
          'Veuillez saisir votre adresse e-mail et votre mot de passe.',
        ),
      );
    }

    try {
      await _dpopService.initialize();
      final response = await _authDio.post<Map<String, dynamic>>(
        loginEndpoint,
        data: LoginRequestDto(email: trimmedEmail, password: password).toJson(),
      );

      final data = response.data;
      if (data == null) {
        return const Result.error(
          AuthException('Réponse invalide du serveur d\'authentification.'),
        );
      }

      final loginDto = LoginResponseDto.fromJson(data);
      if (loginDto.mfaRequired) {
        _pendingMfaChallengeId = loginDto.mfaChallengeId;
        _pendingEmail = trimmedEmail;
        _status = AuthStatus.mfaRequired;
        notifyListeners();
        return const Result.ok(AuthStatus.mfaRequired);
      }

      final tokens = loginDto.tokens!;
      await _tokenStorage.saveTokenPair(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );

      final meResult = await fetchCurrentUser();
      switch (meResult) {
        case Ok<User>(:final value):
          if (value.role.requiresMfa) {
            // Enforce mandatory MFA for Operator / Admin roles even if server
            // unexpectedly skipped the challenge.
            await clearSession();
            return const Result.error(
              AuthException(
                'La vérification MFA est obligatoire pour ce rôle.',
              ),
            );
          }
          _pendingMfaChallengeId = null;
          _pendingEmail = null;
          _status = AuthStatus.authenticated;
          notifyListeners();
          return const Result.ok(AuthStatus.authenticated);
        case Error<User>(:final error):
          await clearSession();
          return Result.error(error);
      }
    } on DioException catch (e) {
      return Result.error(_mapDioException(e, isLogin: true));
    } on FormatException {
      return const Result.error(
        AuthException('Format de réponse d\'authentification invalide.'),
      );
    } on Exception catch (e) {
      return Result.error(AuthException('Erreur inattendue : $e'));
    }
  }

  @override
  Future<Result<User>> verifyMfa({required String code}) async {
    final challengeId = _pendingMfaChallengeId;
    if (challengeId == null || challengeId.isEmpty) {
      return const Result.error(
        AuthException('Aucun défi MFA actif. Veuillez vous reconnecter.'),
      );
    }

    final normalizedCode = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(normalizedCode)) {
      return const Result.error(
        AuthException('Veuillez saisir un code TOTP valide à 6 chiffres.'),
      );
    }

    try {
      await _dpopService.initialize();
      final response = await _authDio.post<Map<String, dynamic>>(
        mfaVerifyEndpoint,
        data: MfaVerifyRequestDto(
          challengeId: challengeId,
          code: normalizedCode,
        ).toJson(),
      );

      final data = response.data;
      if (data == null) {
        return const Result.error(
          AuthException(
            'Réponse invalide du serveur lors de la vérification MFA.',
          ),
        );
      }

      final tokens = TokenPairDto.fromJson(data);
      await _tokenStorage.saveTokenPair(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );

      final meResult = await fetchCurrentUser();
      switch (meResult) {
        case Ok<User>(:final value):
          _pendingMfaChallengeId = null;
          _pendingEmail = null;
          _status = AuthStatus.authenticated;
          notifyListeners();
          return Result.ok(value);
        case Error<User>(:final error):
          await clearSession();
          return Result.error(error);
      }
    } on DioException catch (e) {
      return Result.error(_mapDioException(e, isMfa: true));
    } on FormatException {
      return const Result.error(
        AuthException('Format de réponse MFA invalide.'),
      );
    } on Exception catch (e) {
      return Result.error(AuthException('Erreur inattendue : $e'));
    }
  }

  @override
  Future<Result<User>> fetchCurrentUser() async {
    try {
      final response = await _apiDio.get<Map<String, dynamic>>(meEndpoint);
      final data = response.data;
      if (data == null) {
        return const Result.error(
          AuthException('Impossible de lire le profil utilisateur.'),
        );
      }
      final user = UserProfileDto.fromJson(data).toDomain();
      _currentUser = user;
      return Result.ok(user);
    } on DioException catch (e) {
      return Result.error(_mapDioException(e));
    } on FormatException {
      return const Result.error(
        AuthException('Format de profil utilisateur invalide.'),
      );
    } on Exception catch (e) {
      return Result.error(AuthException('Erreur inattendue : $e'));
    }
  }

  @override
  void cancelMfa() {
    _pendingMfaChallengeId = null;
    _pendingEmail = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  @override
  Future<Result<void>> logout() async {
    try {
      await _apiDio.post<void>(logoutEndpoint);
    } on DioException {
      // Proceed with local purge even if revocation call fails (e.g. offline).
    } finally {
      await clearSession();
    }
    return const Result.ok(null);
  }

  @override
  Future<void> clearSession({bool deleteDpopKey = true}) async {
    await _tokenStorage.clearTokens();
    if (deleteDpopKey) {
      await _dpopService.deleteKeyPair();
    }
    await _encryptedCacheService?.clearAll();
    _currentUser = null;
    _pendingMfaChallengeId = null;
    _pendingEmail = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  AuthException _mapDioException(
    DioException error, {
    bool isLogin = false,
    bool isMfa = false,
  }) {
    final statusCode = error.response?.statusCode;
    final serverMessage = _extractServerMessage(error.response?.data);

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const AuthException(
        'Le serveur ne répond pas. Vérifiez votre connexion réseau.',
      );
    }

    if (error.type == DioExceptionType.badCertificate) {
      return const AuthException(
        'Connexion refusée : certificat serveur non approuvé (TLS / Pinning).',
      );
    }

    if (error.type == DioExceptionType.connectionError) {
      return const AuthException(
        'Impossible de joindre le serveur. Vérifiez votre connexion Internet.',
      );
    }

    if (statusCode == 401) {
      if (isMfa) {
        return AuthException(
          serverMessage ?? 'Code MFA invalide ou expiré.',
          statusCode: 401,
        );
      }
      if (isLogin) {
        return AuthException(
          serverMessage ?? 'Identifiants incorrects.',
          statusCode: 401,
        );
      }
      return AuthException(
        serverMessage ?? 'Session expirée ou révoquée.',
        statusCode: 401,
      );
    }

    if (statusCode == 403) {
      return AuthException(
        serverMessage ?? 'Accès refusé pour ce compte.',
        statusCode: 403,
      );
    }

    if (statusCode == 429) {
      return AuthException(
        serverMessage ?? 'Trop de tentatives. Veuillez réessayer plus tard.',
        statusCode: 429,
      );
    }

    return AuthException(
      serverMessage ??
          'Échec de l\'authentification (${statusCode ?? 'réseau'}).',
      statusCode: statusCode,
    );
  }

  String? _extractServerMessage(Object? data) {
    if (data is Map<String, dynamic>) {
      final msg = data['message'] ?? data['detail'] ?? data['title'];
      if (msg is String && msg.trim().isNotEmpty) {
        return msg.trim();
      }
    }
    return null;
  }
}
