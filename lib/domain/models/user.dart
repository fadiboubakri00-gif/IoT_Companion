/// User roles supported by the IoT Companion platform.
enum UserRole {
  admin,
  operator,
  client;

  /// Parses a role string coming from the backend API.
  static UserRole fromApi(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'admin':
      case 'administrator':
      case 'administrateur':
        return UserRole.admin;
      case 'operator':
      case 'operateur':
      case 'opérateur':
      case 'iot_operator':
      case 'operateur iot':
      case 'opérateur iot':
        return UserRole.operator;
      case 'client':
      default:
        return UserRole.client;
    }
  }

  /// Localized role label displayed in the UI.
  String get displayLabel {
    switch (this) {
      case UserRole.admin:
        return 'Administrateur';
      case UserRole.operator:
        return 'Opérateur IoT';
      case UserRole.client:
        return 'Client';
    }
  }

  /// Whether MFA verification is mandatory for this role.
  bool get requiresMfa => this == UserRole.operator || this == UserRole.admin;
}

/// Immutable domain model representing the authenticated user fetched
/// from `GET /api/auth/me` (never decoded locally from the opaque Nested JWT).
class User {
  const User({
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
  final UserRole role;
  final bool isReadOnly;
  final bool mfaEnabled;
  final String? sessionId;
  final List<String> permissions;

  bool get canSendRpc => !isReadOnly;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is User &&
        other.id == id &&
        other.email == email &&
        other.fullName == fullName &&
        other.role == role &&
        other.isReadOnly == isReadOnly &&
        other.mfaEnabled == mfaEnabled &&
        other.sessionId == sessionId;
  }

  @override
  int get hashCode =>
      Object.hash(id, email, fullName, role, isReadOnly, mfaEnabled, sessionId);
}
