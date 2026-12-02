import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum SyncStatus { synced, syncing, offline }

class SyncBadge extends StatelessWidget {
  final SyncStatus status;
  final VoidCallback? onTap;

  const SyncBadge({
    super.key,
    required this.status,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final IconData icon;
    final String label;

    switch (status) {
      case SyncStatus.synced:
        bg = AppColors.doneGreenLight;
        fg = AppColors.doneGreenDark;
        icon = Icons.cloud_done_rounded;
        label = 'Synced';
        break;
      case SyncStatus.syncing:
        bg = AppColors.primaryBlueLight;
        fg = AppColors.primaryBlueDark;
        icon = Icons.sync_rounded;
        label = 'Syncing';
        break;
      case SyncStatus.offline:
        bg = AppColors.pastelOrange;
        fg = AppColors.iconOrange;
        icon = Icons.cloud_off_rounded;
        label = 'Offline';
        break;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
