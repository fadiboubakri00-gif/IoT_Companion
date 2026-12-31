import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/repositories/auth_repository.dart';
import '../../domain/models/device.dart';
import '../../routing/app_router.dart';
import '../core/app_theme.dart';
import '../core/offline_banner.dart';
import 'dashboard_view_model.dart';

/// Fleet supervision overview styled after `IoT_companion_frontend/dashboard.html`
/// (Aero Blue topbar, 2×2 metric cards with left accent borders, device preview).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.viewModel,
    required this.authRepository,
    super.key,
  });

  final DashboardViewModel viewModel;
  final AuthRepository authRepository;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.viewModel.summary == null) {
        widget.viewModel.loadCommand.execute();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authRepository.currentUser;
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
            title: const Text('Tableau de bord'),
            actions: [
              IconButton(
                key: const Key('dashboard_refresh_button'),
                tooltip: 'Actualiser',
                icon: const Icon(Icons.refresh, size: 20),
                onPressed: () => widget.viewModel.loadCommand.execute(),
              ),
              IconButton(
                key: const Key('dashboard_logout_button'),
                tooltip: 'Déconnexion',
                icon: const Icon(Icons.logout, size: 20),
                onPressed: () => widget.authRepository.logout(),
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

          return RefreshIndicator(
            color: AppColors.blue,
            onRefresh: () => vm.loadCommand.execute(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (vm.summary != null && vm.summary!.isFromCache)
                  OfflineBanner(lastSyncedAt: vm.summary!.lastSyncedAt),
                if (vm.errorMessage != null) ...[
                  Container(
                    key: const Key('dashboard_error_banner'),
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
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Résumé du parc IoT',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.headerText,
                        ),
                      ),
                    ),
                    if (user != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.active,
                          border: Border.all(color: AppColors.activeBorder),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          user.role.displayLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.blueDark,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (vm.summary != null) ...[
                  _StatsGrid(
                    onlineCount: vm.summary!.onlineCount,
                    offlineCount: vm.summary!.offlineCount,
                    lowBatteryCount: vm.summary!.lowBatteryCount,
                    activeAlertsCount: vm.summary!.activeAlertsCount,
                    totalDevices: vm.summary!.totalDevices,
                  ),
                  const SizedBox(height: 16),
                  _DevicePreviewCard(
                    devices: vm.summary!.devices.take(5).toList(),
                    onOpenFullInventory: () => context.go(AppRoutes.devices),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({
    required this.onlineCount,
    required this.offlineCount,
    required this.lowBatteryCount,
    required this.activeAlertsCount,
    required this.totalDevices,
  });

  final int onlineCount;
  final int offlineCount;
  final int lowBatteryCount;
  final int activeAlertsCount;
  final int totalDevices;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.45,
      children: [
        _StatCard(
          key: const Key('stat_online'),
          value: '$onlineCount',
          label: 'En ligne',
          subtitle: 'Sur $totalDevices appareils',
          accentColor: const Color(0xFF16A34A),
        ),
        _StatCard(
          key: const Key('stat_offline'),
          value: '$offlineCount',
          label: 'Hors ligne',
          subtitle: offlineCount == 0
              ? 'Parc disponible'
              : 'À vérifier',
          accentColor: const Color(0xFFDC2626),
        ),
        _StatCard(
          key: const Key('stat_low_battery'),
          value: '$lowBatteryCount',
          label: 'Batterie faible',
          subtitle: '< ${Device.lowBatteryThreshold} %',
          accentColor: const Color(0xFFF59E0B),
        ),
        _StatCard(
          key: const Key('stat_active_alerts'),
          value: '$activeAlertsCount',
          label: 'Alertes actives',
          subtitle: 'Non acquittées',
          accentColor: AppColors.blue,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.subtitle,
    required this.accentColor,
    super.key,
  });

  final String value;
  final String label;
  final String subtitle;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: const Color(0xFFC8D2DC)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Container(width: 4, color: accentColor),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.headerText,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF666666),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DevicePreviewCard extends StatelessWidget {
  const _DevicePreviewCard({
    required this.devices,
    required this.onOpenFullInventory,
  });

  final List<Device> devices;
  final VoidCallback onOpenFullInventory;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFCFDFE), Color(0xFFEDF2F8)],
              ),
              border: Border(bottom: BorderSide(color: Color(0xFFD4DEEA))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Aperçu des appareils',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.headerText,
                  ),
                ),
                TextButton(
                  key: const Key('open_devices_button'),
                  onPressed: onOpenFullInventory,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Inventaire complet'),
                ),
              ],
            ),
          ),
          if (devices.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Aucun appareil disponible.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else
            for (var i = 0; i < devices.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              _DevicePreviewTile(device: devices[i]),
            ],
        ],
      ),
    );
  }
}

class _DevicePreviewTile extends StatelessWidget {
  const _DevicePreviewTile({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) {
    final isOnline = device.isOnline;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  device.id,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (device.lastReading != null) ...[
            Text(
              device.lastReading!,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.headerText,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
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
                color: isOnline ? AppColors.successText : AppColors.dangerText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
