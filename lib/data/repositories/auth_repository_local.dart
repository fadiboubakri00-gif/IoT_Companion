import '../../domain/models/user.dart';
import '../../utils/result.dart';
import '../services/dpop_crypto_service.dart';
import '../services/local/encrypted_cache_service.dart';
import '../services/secure_storage_service.dart';
import 'auth_repository.dart';

/// In-memory [AuthRepository] simulation for decoupled local development
/// (`main_local.dart`) and widget tests (`providersLocal`).
///
/// Role resolution mirrors `IoT_companion_frontend/common.js`:
/// - E-mails containing `admin` -> [UserRole.admin] (MFA required)
/// - E-mails containing `operator` or `dupont` -> [UserRole.operator] (MFA required)
/// - Any other valid e-mail -> [UserRole.client] (direct login without MFA)
///
/// Use [validMfaCode] (`123456`) to pass the simulated TOTP challenge.
/// Passwords `'wrong'` or `'bad'` trigger a simulated `401` rejection.
class AuthRepositoryLocal extends AuthRepository {
  AuthRepositoryLocal({
    this._tokenStorage,
    this._dpopService,
    this._encryptedCacheService,
    this._validMfaCode = '123456',
    this._simulatedDelay = Duration.zero,
  });

  final TokenStorage? _tokenStorage;
  final DpopCryptoService? _dpopService;
  final EncryptedCacheService? _encryptedCacheService;
  final String _validMfaCode;
  final Duration _simulatedDelay;

  AuthStatus _status = AuthStatus.unauthenticated;
  User? _currentUser;
  String? _pendingMfaChallengeId;
  String? _pendingEmail;
  User? _pendingUser;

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
    if (_simulatedDelay > Duration.zero) {
      await Future<void>.delayed(_simulatedDelay);
    }
    return Result.ok(_status);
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

    if (_simulatedDelay > Duration.zero) {
      await Future<void>.delayed(_simulatedDelay);
    }

    if (password == 'wrong' || password == 'bad') {
      return const Result.error(
        AuthException('Identifiants incorrects.', statusCode: 401),
      );
    }

    final user = _resolveSimulatedUser(trimmedEmail);
    if (user.role.requiresMfa) {
      _pendingUser = user;
      _pendingEmail = trimmedEmail;
      _pendingMfaChallengeId = 'local-mfa-challenge';
      _status = AuthStatus.mfaRequired;
      notifyListeners();
      return const Result.ok(AuthStatus.mfaRequired);
    }

    await _tokenStorage?.saveTokenPair(
      accessToken: 'local-opaque-nested-jwt',
      refreshToken: 'local-refresh-token',
    );
    _currentUser = user;
    _pendingUser = null;
    _pendingEmail = null;
    _pendingMfaChallengeId = null;
    _status = AuthStatus.authenticated;
    notifyListeners();
    return const Result.ok(AuthStatus.authenticated);
  }

  @override
  Future<Result<User>> verifyMfa({required String code}) async {
    if (_pendingMfaChallengeId == null || _pendingUser == null) {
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

    if (_simulatedDelay > Duration.zero) {
      await Future<void>.delayed(_simulatedDelay);
    }

    if (normalizedCode != _validMfaCode) {
      return const Result.error(
        AuthException('Code MFA invalide ou expiré.', statusCode: 401),
      );
    }

    final authenticatedUser = _pendingUser!;
    await _tokenStorage?.saveTokenPair(
      accessToken: 'local-opaque-nested-jwt',
      refreshToken: 'local-refresh-token',
    );
    _currentUser = authenticatedUser;
    _pendingUser = null;
    _pendingEmail = null;
    _pendingMfaChallengeId = null;
    _status = AuthStatus.authenticated;
    notifyListeners();
    return Result.ok(authenticatedUser);
  }

  @override
  Future<Result<User>> fetchCurrentUser() async {
    final user = _currentUser;
    if (user == null) {
      return const Result.error(
        AuthException('Session expirée ou révoquée.', statusCode: 401),
      );
    }
    return Result.ok(user);
  }

  @override
  void cancelMfa() {
    _pendingUser = null;
    _pendingEmail = null;
    _pendingMfaChallengeId = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  @override
  Future<Result<void>> logout() async {
    await clearSession();
    return const Result.ok(null);
  }

  @override
  Future<void> clearSession({bool deleteDpopKey = true}) async {
    await _tokenStorage?.clearTokens();
    if (deleteDpopKey) {
      await _dpopService?.deleteKeyPair();
    }
    await _encryptedCacheService?.clearAll();
    _currentUser = null;
    _pendingUser = null;
    _pendingEmail = null;
    _pendingMfaChallengeId = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  User _resolveSimulatedUser(String email) {
    final lower = email.toLowerCase();
    if (lower.contains('admin')) {
      return User(
        id: 'local-admin',
        email: email,
        fullName: 'Administrateur Système',
        role: UserRole.admin,
        mfaEnabled: true,
        sessionId: 'local-session-admin',
      );
    }
    if (lower.contains('operator') || lower.contains('dupont')) {
      return User(
        id: 'local-operator',
        email: email,
        fullName: 'Marie Dupont',
        role: UserRole.operator,
        mfaEnabled: true,
        sessionId: 'local-session-operator',
      );
    }
    return User(
      id: 'local-client',
      email: email,
      fullName: 'Pierre Martin',
      role: UserRole.client,
      mfaEnabled: false,
      sessionId: 'local-session-client',
    );
  }
}
