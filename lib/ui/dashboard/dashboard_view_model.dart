import 'package:flutter/foundation.dart';

import '../../domain/use_cases/load_dashboard_use_case.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

/// ViewModel driving [DashboardScreen] via [LoadDashboardUseCase].
class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({required this._loadDashboardUseCase}) {
    loadCommand = Command0<DashboardSummary>(_load);
  }

  final LoadDashboardUseCase _loadDashboardUseCase;

  late final Command0<DashboardSummary> loadCommand;

  DashboardSummary? _summary;
  String? _errorMessage;

  DashboardSummary? get summary => _summary;
  String? get errorMessage => _errorMessage;
  bool get isLoading => loadCommand.running && _summary == null;

  Future<Result<DashboardSummary>> _load() async {
    _errorMessage = null;
    notifyListeners();

    final result = await _loadDashboardUseCase(forceRefresh: true);
    switch (result) {
      case Ok<DashboardSummary>(:final value):
        _summary = value;
      case Error<DashboardSummary>(:final error):
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
    }
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    loadCommand.dispose();
    super.dispose();
  }
}
