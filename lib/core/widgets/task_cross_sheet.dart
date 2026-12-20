import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/date_time_utils.dart';

enum TaskCrossAction { shiftNextDay, rescheduleDate, delete }

class TaskCrossResult {
  final TaskCrossAction action;
  final String? targetDate; // YYYY-MM-DD when action == rescheduleDate

  const TaskCrossResult({required this.action, this.targetDate});
}

/// Bottom sheet shown when the user taps the Cross (✗) button on a task.
/// Offers three clear choices: Shift to Next Day, Reschedule to Date, or Delete.
class TaskCrossSheet extends StatelessWidget {
  final String taskTitle;
  final String currentDate;

  const TaskCrossSheet({
    super.key,
    required this.taskTitle,
    required this.currentDate,
  });

  static Future<TaskCrossResult?> show(
    BuildContext context, {
    required String taskTitle,
    required String currentDate,
  }) {
    return showModalBottomSheet<TaskCrossResult>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => TaskCrossSheet(
        taskTitle: taskTitle,
        currentDate: currentDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseDate = DateTimeUtils.parseStorageDate(currentDate);
    final tomorrow = baseDate.add(const Duration(days: 1));
    final tomorrowLabel =
        DateTimeUtils.formatDisplayDate(DateTimeUtils.toStorageDate(tomorrow));

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Could not finish this task?',
            style: AppTypography.heading2.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 4),
          Text(
            taskTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodyMuted.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 18),

          // Option 1: Shift to Next Day (1-tap)
          _ActionTile(
            icon: Icons.fast_forward_rounded,
            iconBg: AppColors.pastelBlue,
            iconColor: AppColors.primaryBlue,
            title: 'Shift to Next Day',
            subtitle: 'Move to $tomorrowLabel',
            onTap: () {
              Navigator.of(context).pop(
                TaskCrossResult(
                  action: TaskCrossAction.shiftNextDay,
                  targetDate: DateTimeUtils.toStorageDate(tomorrow),
                ),
              );
            },
          ),
          const SizedBox(height: 10),

          // Option 2: Reschedule to a custom future date
          _ActionTile(
            icon: Icons.calendar_month_rounded,
            iconBg: const Color(0xFFFFF3E0),
            iconColor: const Color(0xFFE65100),
            title: 'Reschedule to Date',
            subtitle: 'Pick any upcoming day',
            onTap: () async {
              final now = DateTime.now();
              final firstDate = DateTime(now.year, now.month, now.day);
              final picked = await showDatePicker(
                context: context,
                initialDate: tomorrow.isBefore(firstDate) ? firstDate : tomorrow,
                firstDate: firstDate,
                lastDate: firstDate.add(const Duration(days: 365)),
              );
              if (picked != null && context.mounted) {
                Navigator.of(context).pop(
                  TaskCrossResult(
                    action: TaskCrossAction.rescheduleDate,
                    targetDate: DateTimeUtils.toStorageDate(picked),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 10),

          // Option 3: Delete task
          _ActionTile(
            icon: Icons.delete_outline_rounded,
            iconBg: AppColors.dueRedLight,
            iconColor: AppColors.dueRedDark,
            title: 'Delete Task',
            subtitle: 'Remove permanently',
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete task?'),
                  content: Text('Delete "$taskTitle"?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.dueRedDark,
                      ),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (confirm == true && context.mounted) {
                Navigator.of(context).pop(
                  const TaskCrossResult(action: TaskCrossAction.delete),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardWhite,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.heading3.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: AppTypography.bodyMuted.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
