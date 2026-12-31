/// Severity levels for IoT platform alerts.
enum AlertSeverity {
  critical,
  warning,
  security,
  info;

  String get displayLabel {
    switch (this) {
      case AlertSeverity.critical:
        return 'Critique';
      case AlertSeverity.warning:
        return 'Avertissement';
      case AlertSeverity.security:
        return 'Sécurité';
      case AlertSeverity.info:
        return 'Info';
    }
  }
}

/// Immutable domain model representing a platform alert.
/// Extended in Sprint 4 when full alert management and acknowledgment land.
class Alert {
  const Alert({
    required this.id,
    required this.title,
    required this.severity,
    required this.timestamp,
    this.deviceId,
    this.acknowledged = false,
  });

  final String id;
  final String title;
  final AlertSeverity severity;
  final DateTime timestamp;
  final String? deviceId;
  final bool acknowledged;
}
