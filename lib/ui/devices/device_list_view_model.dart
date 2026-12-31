import 'package:flutter/foundation.dart';

import '../../data/repositories/device_repository.dart';
import '../../domain/models/device.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

/// Filter options for device status displayed as chips in [DeviceListScreen].
enum DeviceStatusFilter {
  all,
  online,
  offline,
  lowBattery;

  String get displayLabel {
    switch (this) {
      case DeviceStatusFilter.all:
        return 'Tous';
      case DeviceStatusFilter.online:
        return 'En ligne';
      case DeviceStatusFilter.offline:
        return 'Hors ligne';
      case DeviceStatusFilter.lowBattery:
        return 'Batterie faible';
    }
  }
}

/// ViewModel driving [DeviceListScreen] with search and status/group filtering.
class DeviceListViewModel extends ChangeNotifier {
  DeviceListViewModel({required this._deviceRepository}) {
    loadCommand = Command0<DeviceSnapshot>(_load);
  }

  final DeviceRepository _deviceRepository;

  late final Command0<DeviceSnapshot> loadCommand;

  List<Device> _allDevices = const [];
  bool _isFromCache = false;
  DateTime? _lastSyncedAt;
  String? _errorMessage;

  String _searchQuery = '';
  DeviceStatusFilter _statusFilter = DeviceStatusFilter.all;
  String? _selectedGroup;

  bool get isLoading => loadCommand.running && _allDevices.isEmpty;
  bool get isFromCache => _isFromCache;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  DeviceStatusFilter get statusFilter => _statusFilter;
  String? get selectedGroup => _selectedGroup;

  /// Distinct sorted list of device groups present in the loaded fleet.
  List<String> get availableGroups {
    final groups = <String>{
      for (final d in _allDevices)
        if (d.groupName != null && d.groupName!.trim().isNotEmpty)
          d.groupName!.trim(),
    }.toList()..sort();
    return groups;
  }

  /// Devices matching the current search query, status filter, and group filter.
  List<Device> get filteredDevices {
    final query = _searchQuery.trim().toLowerCase();
    return _allDevices
        .where((device) {
          if (query.isNotEmpty) {
            final matchesId = device.id.toLowerCase().contains(query);
            final matchesName = device.name.toLowerCase().contains(query);
            if (!matchesId && !matchesName) return false;
          }

          switch (_statusFilter) {
            case DeviceStatusFilter.all:
              break;
            case DeviceStatusFilter.online:
              if (!device.isOnline) return false;
            case DeviceStatusFilter.offline:
              if (!device.isOffline) return false;
            case DeviceStatusFilter.lowBattery:
              if (!device.isLowBattery) return false;
          }

          if (_selectedGroup != null && device.groupName != _selectedGroup) {
            return false;
          }

          return true;
        })
        .toList(growable: false);
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(DeviceStatusFilter filter) {
    if (_statusFilter == filter) return;
    _statusFilter = filter;
    notifyListeners();
  }

  void setSelectedGroup(String? group) {
    if (_selectedGroup == group) return;
    _selectedGroup = group;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _statusFilter = DeviceStatusFilter.all;
    _selectedGroup = null;
    notifyListeners();
  }

  Future<Result<DeviceSnapshot>> _load() async {
    _errorMessage = null;
    notifyListeners();

    final result = await _deviceRepository.getDevices(forceRefresh: true);
    switch (result) {
      case Ok<DeviceSnapshot>(:final value):
        _allDevices = value.devices;
        _isFromCache = value.isFromCache;
        _lastSyncedAt = value.lastSyncedAt;
      case Error<DeviceSnapshot>(:final error):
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
