import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../utils/quantity_detector.dart';
import 'icon_tile.dart';

/// Task Card adhering strictly to SAVAIRA design specifications:
/// - Left pastel icon tile
/// - Title (bold), short description (grey)
/// - Clock icon + time in blue, duration badge, daily/shifted/assigned badges
/// - Optional quantity counter row with - / + and "Shift remaining" action
/// - Right actions: Cross (✗) button when pending + Tick (✓) circle
/// - Optional comment bubble indicator
class TaskCard extends StatelessWidget {
  final String title;
  final String description;
  final String time;
  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final bool isDone;
  final bool isDue;
  final bool isDaily;
  final bool isShifted;
  final bool isAutoShifted;
  final bool needsTimeSelection;
  final String? assignedByLabel;
  final int? durationMinutes;
  final int? targetCount;
  final int completedCount;
  final String? unitLabel;
  final int commentCount;
  final String? ownerLabel;
  final VoidCallback? onTap;
  final VoidCallback? onToggleDone;
  final VoidCallback? onCrossTap;
  final VoidCallback? onCommentTap;
  final ValueChanged<int>? onUpdateCount;
  final VoidCallback? onShiftRemaining;

  const TaskCard({
    super.key,
    required this.title,
    required this.description,
    required this.time,
    required this.icon,
    this.iconBg = AppColors.pastelBlue,
    this.iconFg = AppColors.iconBlue,
    required this.isDone,
    this.isDue = false,
    this.isDaily = false,
    this.isShifted = false,
    this.isAutoShifted = false,
    this.needsTimeSelection = false,
    this.assignedByLabel,
    this.durationMinutes,
    this.targetCount,
    this.completedCount = 0,
    this.unitLabel,
    this.commentCount = 0,
    this.ownerLabel,
    this.onTap,
    this.onToggleDone,
    this.onCrossTap,
    this.onCommentTap,
    this.onUpdateCount,
    this.onShiftRemaining,
  });

  bool get _hasQuantity => targetCount != null && targetCount! > 0;

  @override
  Widget build(BuildContext context) {
    final durationText =
        durationMinutes != null ? QuantityDetector.formatDuration(durationMinutes!) : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: AppTheme.cardBorderRadius,
        boxShadow: AppTheme.cardShadow,
        border: Border.all(
          color: isDone
              ? AppColors.doneGreen.withValues(alpha: 0.25)
              : (isDue
                  ? AppColors.dueRed.withValues(alpha: 0.25)
                  : AppColors.borderSubtle.withValues(alpha: 0.6)),
          width: 1.1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppTheme.cardBorderRadius,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    // Pastel Icon Tile
                    IconTile(
                      icon: icon,
                      backgroundColor: isDone ? AppColors.doneGreenLight : iconBg,
                      iconColor: isDone ? AppColors.doneGreenDark : iconFg,
                      size: 46,
                      iconSize: 22,
                    ),
                    const SizedBox(width: 12),

                    // Title, description & time/badges
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.heading3.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              decoration: isDone ? TextDecoration.lineThrough : null,
                              color: isDone
                                  ? AppColors.textMuted
                                  : AppColors.textNavy,
                            ),
                          ),
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyMuted.copyWith(
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 13,
                                    color: needsTimeSelection
                                        ? const Color(0xFFE65100)
                                        : AppColors.primaryBlue,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    needsTimeSelection ? 'Set time' : time,
                                    style: AppTypography.caption.copyWith(
                                      color: needsTimeSelection
                                          ? const Color(0xFFE65100)
                                          : AppColors.primaryBlue,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              if (durationText.isNotEmpty)
                                _SmallBadge(
                                  text: durationText,
                                  bg: const Color(0xFFEEF2FF),
                                  fg: const Color(0xFF3F51B5),
                                ),
                              if (_hasQuantity)
                                _SmallBadge(
                                  text: unitLabel != null && unitLabel!.isNotEmpty
                                      ? '$targetCount $unitLabel'
                                      : '×$targetCount',
                                  bg: const Color(0xFFE3F2FD),
                                  fg: AppColors.primaryBlueDark,
                                ),
                              if (isDaily)
                                const _SmallBadge(
                                  text: 'Daily',
                                  bg: Color(0xFFE8F5E9),
                                  fg: Color(0xFF2E7D32),
                                ),
                              if (isShifted)
                                _SmallBadge(
                                  text: isAutoShifted ? 'Auto-shifted' : 'Shifted',
                                  bg: const Color(0xFFFFF3E0),
                                  fg: const Color(0xFFE65100),
                                ),
                              if (assignedByLabel != null &&
                                  assignedByLabel!.isNotEmpty)
                                _SmallBadge(
                                  text: 'By $assignedByLabel',
                                  bg: const Color(0xFFF3E5F5),
                                  fg: const Color(0xFF6A1B9A),
                                ),
                              if (isDue && !isDone)
                                const _SmallBadge(
                                  text: 'Due',
                                  bg: AppColors.dueRedLight,
                                  fg: AppColors.dueRedDark,
                                ),
                              if (commentCount > 0)
                                GestureDetector(
                                  onTap: onCommentTap,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        size: 12,
                                        color: AppColors.textMuted,
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        '$commentCount',
                                        style: AppTypography.caption.copyWith(
                                          fontSize: 11,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (ownerLabel != null && ownerLabel!.isNotEmpty)
                                _SmallBadge(
                                  text: ownerLabel!,
                                  bg: AppColors.primaryBlueLight
                                      .withValues(alpha: 0.7),
                                  fg: AppColors.primaryBlueDark,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 6),

                    // Cross (✗) Button — shown when pending & handler provided
                    if (onCrossTap != null && !isDone) ...[
                      GestureDetector(
                        onTap: onCrossTap,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: AppColors.dueRedLight.withValues(alpha: 0.7),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.dueRed.withValues(alpha: 0.6),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 17,
                            color: AppColors.dueRedDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],

                    // Status Check Button (✓) — always clearly shows Tick icon
                    GestureDetector(
                      onTap: onToggleDone,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: isDone
                              ? AppColors.doneGreen
                              : AppColors.doneGreenLight.withValues(alpha: 0.7),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDone
                                ? AppColors.doneGreen
                                : AppColors.doneGreen.withValues(alpha: 0.7),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: 17,
                          color: isDone ? Colors.white : AppColors.doneGreenDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SmallBadge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;

  const _SmallBadge({required this.text, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: AppTypography.caption.copyWith(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
