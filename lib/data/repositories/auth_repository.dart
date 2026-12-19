import 'package:flutter/foundation.dart';

import '../../domain/models/user.dart';
import '../../utils/result.dart';

/// Authentication state exposed by [AuthRepository].
enum AuthStatus { unauthenticated, mfaRequired, authenticated }

/// Domain-friendly authentication exception carrying a localized user message.
class AuthException implements Exception {
  const AuthException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Single Source of Truth (SSOT) contract for authentication state,
/// MFA verification, opaque Nested JWT lifecycle, and `/api/auth/me` profile.
///
/// Implemented by `AuthRepositoryRemote` (real HTTPS backend with DPoP) and
/// `AuthRepositoryLocal` (in-memory simulation for local development & tests).
abstract class AuthRepository extends ChangeNotifier {
  AuthStatus get status;
  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isMfaRequired => status == AuthStatus.mfaRequired;
  User? get currentUser;
  String? get pendingMfaChallengeId;
  String? get pendingEmail;

  /// Restores an existing session if stored tokens are still valid according
  /// to `GET /api/auth/me` (never decodes the opaque Nested JWT locally).
  Future<Result<AuthStatus>> restoreSession();

  /// Submits e-mail and password credentials.
  /// Transitions to [AuthStatus.mfaRequired] when MFA verification is required,
  /// or [AuthStatus.authenticated] when authentication completes directly.
  Future<Result<AuthStatus>> login({
    required String email,
    required String password,
  });

  /// Completes the MFA / TOTP verification step.
  Future<Result<User>> verifyMfa({required String code});

  /// Fetches the authenticated user's profile and session metadata.
  Future<Result<User>> fetchCurrentUser();

  /// Cancels an in-progress MFA step and returns to the credentials form.
  void cancelMfa();

  /// Explicitly revokes the server session (best effort) and clears local state.
  Future<Result<void>> logout();

  /// Immediately purges stored tokens, the DPoP key pair (when [deleteDpopKey]
  /// is `true`), and active session state, transitioning to
  /// [AuthStatus.unauthenticated] so `GoRouter` redirects to `/login`.
  Future<void> clearSession({bool deleteDpopKey = true});
}
