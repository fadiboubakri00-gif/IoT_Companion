import '../../domain/models/alert.dart';
import '../../utils/result.dart';
import 'alert_repository.dart';

/// Minimal Sprint 2 stub providing sample alerts so the dashboard active-alert
/// counter compiles and displays realistic data before Sprint 4 lands.
class AlertRepositoryLocal implements AlertRepository {
  AlertRepositoryLocal({List<Alert>? seedAlerts})
    : _alerts = seedAlerts ?? defaultSeedAlerts;

  final List<Alert> _alerts;

  static final List<Alert> defaultSeedAlerts = [
    Alert(
      id: 'ALT-001',
      title: 'Délai dépassé sur Station Météo Sud',
      severity: AlertSeverity.critical,
      deviceId: 'DEV-B01',
      timestamp: DateTime(2026, 12, 26, 14, 15),
    ),
    Alert(
      id: 'ALT-002',
      title: 'Batterie faible (14 %) sur Vanne Irrigation',
      severity: AlertSeverity.warning,
      deviceId: 'DEV-A03',
      timestamp: DateTime(2026, 12, 26, 18, 5),
    ),
    Alert(
      id: 'ALT-003',
      title: 'Appareil hors ligne : Détecteur Porte Entrepôt',
      severity: AlertSeverity.warning,
      deviceId: 'DEV-C02',
      timestamp: DateTime(2026, 12, 26, 16, 35),
    ),
    Alert(
      id: 'ALT-004',
      title: 'Maintenance planifiée terminée',
      severity: AlertSeverity.info,
      deviceId: 'DEV-C03',
      timestamp: DateTime(2026, 12, 26, 9, 0),
      acknowledged: true,
    ),
  ];

  @override
  Future<Result<List<Alert>>> getAlerts() async {
    return Result.ok(List<Alert>.unmodifiable(_alerts));
  }

  @override
  Future<Result<int>> getUnacknowledgedCount() async {
    final count = _alerts.where((a) => !a.acknowledged).length;
    return Result.ok(count);
  }
}
