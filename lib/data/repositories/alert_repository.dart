import '../../domain/models/alert.dart';
import '../../utils/result.dart';

/// Contract for reading and counting IoT alerts.
/// Full API synchronization and acknowledgment land in Sprint 4.
abstract interface class AlertRepository {
  Future<Result<List<Alert>>> getAlerts();

  Future<Result<int>> getUnacknowledgedCount();
}
