import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/device.dart';
import '../../routing/app_router.dart';
import '../core/app_theme.dart';
import '../core/offline_banner.dart';
import 'device_list_view_model.dart';

/// Searchable and filterable inventory of accessible IoT devices styled after
/// `IoT_companion_frontend/devices.html`.
class DeviceListScreen extends StatefulWidget {
  const DeviceListScreen({required this.viewModel, super.key});

  final DeviceListViewModel viewModel;

  @override
  State<DeviceListScreen> createState() => _DeviceListScreenState();
}

class _DeviceListScreenState extends State<DeviceListScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.viewModel.filteredDevices.isEmpty) {
        widget.viewModel.loadCommand.execute();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: Container(
          decoration: const BoxDecoration(
            gradient: AppTheme.topBarGradient,
            border: Border(bottom: BorderSide(color: Color(0xFF9FB3C8))),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Tableau de bord',
              onPressed: () => context.go(AppRoutes.dashboard),
            ),
            title: const Text('Appareils'),
            actions: [
              IconButton(
                tooltip: 'Actualiser',
                icon: const Icon(Icons.refresh, size: 20),
                onPressed: () => widget.viewModel.loadCommand.execute(),
              ),
            ],
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          widget.viewModel,
          widget.viewModel.loadCommand,
        ]),
        builder: (context, _) {
          final vm = widget.viewModel;
          if (vm.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.blue),
            );
          }

          final devices = vm.filteredDevices;
          final groups = vm.availableGroups;

          return Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                decoration: const BoxDecoration(
                  color: Color(0xFFF4F6F9),
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      key: const Key('device_search_field'),
                      controller: _searchController,
                      onChanged: vm.setSearchQuery,
                      decoration: InputDecoration(
                        hintText: 'Rechercher par nom ou identifiant...',
                        prefixIcon: const Icon(
                          Icons.search,
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                        suffixIcon: vm.searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  vm.setSearchQuery('');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final filter in DeviceStatusFilter.values) ...[
                            _AeroFilterChip(
                              key: Key('status_chip_${filter.name}'),
                              label: filter.displayLabel,
                              selected: vm.statusFilter == filter,
                              onSelected: () => vm.setStatusFilter(filter),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                    if (groups.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _AeroFilterChip(
                              key: const Key('group_chip_all'),
                              label: 'Tous les groupes',
                              selected: vm.selectedGroup == null,
                              onSelected: () => vm.setSelectedGroup(null),
                            ),
                            const SizedBox(width: 6),
                            for (final group in groups) ...[
                              _AeroFilterChip(
                                key: Key('group_chip_$group'),
                                label: group,
                                selected: vm.selectedGroup == group,
                                onSelected: () => vm.setSelectedGroup(group),
                              ),
                              const SizedBox(width: 6),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.blue,
                  onRefresh: () => vm.loadCommand.execute(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(14),
                    children: [
                      if (vm.isFromCache)
                        OfflineBanner(lastSyncedAt: vm.lastSyncedAt),
                      if (vm.errorMessage != null)
                        Container(
                          padding: const EdgeInsets.all(10),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppColors.dangerBg,
                            border: Border.all(color: AppColors.dangerBorder),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            vm.errorMessage!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.dangerText,
                            ),
                          ),
                        ),
                      if (devices.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(24),
                          alignment: Alignment.center,
                          child: Column(
                            children: [
                              const Icon(
                                Icons.devices_other,
                                size: 36,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Aucun appareil ne correspond à vos critères.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                              if (vm.searchQuery.isNotEmpty ||
                                  vm.statusFilter != DeviceStatusFilter.all ||
                                  vm.selectedGroup != null) ...[
                                const SizedBox(height: 10),
                                OutlinedButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    vm.clearFilters();
                                  },
                                  child: const Text(
                                    'Réinitialiser les filtres',
                                  ),
                                ),
                              ],
                            ],
                          ),
                        )
                      else
                        for (final device in devices) ...[
                          _DeviceCard(device: device),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AeroFilterChip extends StatelessWidget {
  const _AeroFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? AppColors.blueDark : AppColors.text,
        ),
      ),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      backgroundColor: Colors.white,
      selectedColor: AppColors.active,
      side: BorderSide(
        color: selected ? AppColors.blueLight : AppColors.inputBorder,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) {
    final isOnline = device.isOnline;
    final battery = device.batteryLevel;
    final batteryColor = battery == null
        ? AppColors.border
        : battery < Device.lowBatteryThreshold
        ? const Color(0xFFC83232)
        : battery < 50
        ? const Color(0xFFD88716)
        : const Color(0xFF3CA83C);

    return Container(
      key: Key('device_card_${device.id}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.headerText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        device.id,
                        if (device.groupName != null) device.groupName!,
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isOnline ? AppColors.successBg : AppColors.dangerBg,
                  border: Border.all(
                    color: isOnline
                        ? AppColors.successBorder
                        : AppColors.dangerBorder,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text(
                  device.status.displayLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isOnline
                        ? AppColors.successText
                        : AppColors.dangerText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (device.lastReading != null)
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.sensors,
                        size: 16,
                        color: AppColors.blue,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Dernière mesure : ${device.lastReading!}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
              if (battery != null) ...[
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$battery %',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: battery < Device.lowBatteryThreshold
                            ? AppColors.danger
                            : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      width: 64,
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E2E2),
                        border: Border.all(color: const Color(0xFFBCBCBC)),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: (battery.clamp(0, 100)) / 100,
                        child: Container(color: batteryColor),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
