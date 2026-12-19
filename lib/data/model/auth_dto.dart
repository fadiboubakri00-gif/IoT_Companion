import '../../domain/models/user.dart';

/// Request payload for `POST /api/auth/login`.
class LoginRequestDto {
  const LoginRequestDto({required this.email, required this.password});

  final String email;
  final String password;

  Map<String, dynamic> toJson() => {'email': email, 'password': password};
}

/// Request payload for `POST /api/auth/mfa/verify`.
class MfaVerifyRequestDto {
  const MfaVerifyRequestDto({required this.challengeId, required this.code});

  final String challengeId;
  final String code;

  Map<String, dynamic> toJson() => {'challengeId': challengeId, 'code': code};
}

/// Request payload for `POST /api/auth/refresh`.
class RefreshTokenRequestDto {
  const RefreshTokenRequestDto({required this.refreshToken});

  final String refreshToken;

  Map<String, dynamic> toJson() => {'refreshToken': refreshToken};
}

/// Token pair returned by login, MFA verification, or token rotation.
/// [accessToken] is an opaque Nested JWT (ES256 JWS inside A128GCM JWE)
/// and must never be decoded client-side.
class TokenPairDto {
  const TokenPairDto({
    required this.accessToken,
    required this.refreshToken,
    this.expiresInSeconds,
  });

  final String accessToken;
  final String refreshToken;
  final int? expiresInSeconds;

  factory TokenPairDto.fromJson(Map<String, dynamic> json) {
    final accessToken = json['accessToken'] as String?;
    final refreshToken = json['refreshToken'] as String?;
    if (accessToken == null ||
        accessToken.isEmpty ||
        refreshToken == null ||
        refreshToken.isEmpty) {
      throw const FormatException(
        'Missing accessToken or refreshToken in API response.',
      );
    }
    return TokenPairDto(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresInSeconds: (json['expiresIn'] ?? json['expiresInSeconds']) as int?,
    );
  }
}

/// Response payload for `POST /api/auth/login`.
/// Either returns a [tokens] pair immediately or requires an MFA step.
class LoginResponseDto {
  const LoginResponseDto({
    this.mfaRequired = false,
    this.mfaChallengeId,
    this.tokens,
  });

  final bool mfaRequired;
  final String? mfaChallengeId;
  final TokenPairDto? tokens;

  factory LoginResponseDto.fromJson(Map<String, dynamic> json) {
    final mfaRequired = json['mfaRequired'] as bool? ?? false;
    if (mfaRequired) {
      final challengeId =
          (json['mfaChallengeId'] ?? json['challengeId']) as String?;
      if (challengeId == null || challengeId.isEmpty) {
        throw const FormatException(
          'Missing mfaChallengeId when mfaRequired is true.',
        );
      }
      return LoginResponseDto(mfaRequired: true, mfaChallengeId: challengeId);
    }
    return LoginResponseDto(
      mfaRequired: false,
      tokens: TokenPairDto.fromJson(json),
    );
  }
}

/// Response payload for `GET /api/auth/me`.
class UserProfileDto {
  const UserProfileDto({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.isReadOnly = false,
    this.mfaEnabled = false,
    this.sessionId,
    this.permissions = const [],
  });

  final String id;
  final String email;
  final String fullName;
  final String role;
  final bool isReadOnly;
  final bool mfaEnabled;
  final String? sessionId;
  final List<String> permissions;

  factory UserProfileDto.fromJson(Map<String, dynamic> json) {
    final rawPermissions = json['permissions'];
    return UserProfileDto(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['name'] ?? json['email'] ?? '')
          .toString(),
      role: (json['role'] ?? 'client').toString(),
      isReadOnly: json['isReadOnly'] as bool? ?? false,
      mfaEnabled: json['mfaEnabled'] as bool? ?? false,
      sessionId: json['sessionId'] as String?,
      permissions: rawPermissions is List
          ? rawPermissions.map((e) => e.toString()).toList(growable: false)
          : const [],
    );
  }

  User toDomain() => User(
    id: id,
    email: email,
    fullName: fullName,
    role: UserRole.fromApi(role),
    isReadOnly: isReadOnly,
    mfaEnabled: mfaEnabled,
    sessionId: sessionId,
    permissions: permissions,
  );
}
