import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Warning banner displayed when data is served from the local cache while
/// offline, showing the timestamp of the last successful synchronization.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    this.lastSyncedAt,
    super.key,
  });

  final DateTime? lastSyncedAt;

  static String formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year à $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final syncText = lastSyncedAt != null
        ? 'Dernière synchronisation : ${formatTimestamp(lastSyncedAt!)}'
        : 'Aucune synchronisation récente';

    return Container(
      key: const Key('offline_banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        border: Border.all(color: AppColors.warningBorder),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.cloud_off,
            size: 18,
            color: AppColors.warningText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mode hors connexion',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warningText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  syncText,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.warningText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
