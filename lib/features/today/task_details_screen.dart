import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/icon_tile.dart';
import '../../domain/models/task_model.dart';
import '../../providers/app_providers.dart';

class TaskDetailsScreen extends ConsumerStatefulWidget {
  final TaskItem task;
  final VoidCallback onBack;
  final ValueChanged<TaskItem> onEdit;
  final ValueChanged<TaskItem> onOpenComments;

  const TaskDetailsScreen({
    super.key,
    required this.task,
    required this.onBack,
    required this.onEdit,
    required this.onOpenComments,
  });

  @override
  ConsumerState<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends ConsumerState<TaskDetailsScreen> {
  Future<void> _deleteNow(TaskItem task) async {
    await ref.read(plannerActionsProvider).deleteTask(task);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 1),
        content: Text('Deleted "${task.title}"'),
        backgroundColor: AppColors.textNavy,
      ),
    );
    widget.onBack();
  }

  void _confirmDelete(TaskItem task) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppTheme.cardBorderRadius),
        title: const Text('Delete Task', style: AppTypography.heading3),
        content: Text(
          'Are you sure you want to delete "${task.title}"?',
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dueRed,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _deleteNow(task);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksProvider(widget.task.ownerUserId));
    final currentTask = tasksAsync.valueOrNull?.firstWhere(
          (t) => t.id == widget.task.id,
          orElse: () => widget.task,
        ) ??
        widget.task;

    final iconItem = AppIcons.getByKey(currentTask.iconKey);
    final isDone = currentTask.isDone;
    final liveCommentsCount =
        ref.watch(commentsProvider(currentTask.id)).valueOrNull?.length ??
            currentTask.commentCount;

    return Scaffold(
      backgroundColor: AppColors.bgGradientStart,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: const Text('Task Details'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onSelected: (val) {
              if (val == 'edit') {
                widget.onEdit(currentTask);
              } else if (val == 'delete') {
                _confirmDelete(currentTask);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined,
                        size: 18, color: AppColors.primaryBlue),
                    SizedBox(width: 8),
                    Text('Edit Task'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded,
                        size: 18, color: AppColors.dueRed),
                    SizedBox(width: 8),
                    Text('Delete Task',
                        style: TextStyle(color: AppColors.dueRed)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            // Header Card with Big Icon Tile
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
                border: Border.all(
                  color: AppColors.borderSubtle.withValues(alpha: 0.6),
                ),
              ),
              child: Column(
                children: [
                  IconTile(
                    icon: iconItem.icon,
                    backgroundColor:
                        isDone ? AppColors.doneGreenLight : iconItem.bg,
                    iconColor: isDone ? AppColors.doneGreenDark : iconItem.fg,
                    size: 64,
                    iconSize: 32,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    currentTask.title,
                    textAlign: TextAlign.center,
                    style: AppTypography.heading2,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDone
                          ? AppColors.doneGreenLight
                          : AppColors.dueRedLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isDone
                          ? 'Done'
                          : (currentTask.isDue ? 'Due' : 'Pending'),
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isDone
                            ? AppColors.doneGreenDark
                            : AppColors.dueRedDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Description Card
            if (currentTask.description.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: AppTheme.cardBorderRadius,
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Description', style: AppTypography.caption),
                    const SizedBox(height: 6),
                    Text(currentTask.description, style: AppTypography.body),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Schedule & Details Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                children: [
                  _buildDetailRow(
                    icon: Icons.calendar_today_rounded,
                    label: 'Date',
                    value: DateTimeUtils.formatDisplayDate(currentTask.date),
                  ),
                  const Divider(height: 20, color: AppColors.divider),
                  _buildDetailRow(
                    icon: Icons.access_time_rounded,
                    label: 'Time',
                    value: currentTask.time,
                  ),
                  const Divider(height: 20, color: AppColors.divider),
                  _buildDetailRow(
                    icon: Icons.notifications_active_outlined,
                    label: 'Reminder',
                    value: currentTask.reminderMinutes < 0
                        ? 'Off'
                        : (currentTask.reminderMinutes > 0
                            ? '${currentTask.reminderMinutes} min before'
                            : 'At task time'),
                  ),
                  if (currentTask.goalTitle != null) ...[
                    const Divider(height: 20, color: AppColors.divider),
                    _buildDetailRow(
                      icon: Icons.track_changes_rounded,
                      label: 'Related Goal',
                      value: currentTask.goalTitle!,
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Comments Button
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => widget.onOpenComments(currentTask),
                  borderRadius: AppTheme.cardBorderRadius,
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryBlueLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Comments',
                                style: AppTypography.heading3),
                            Text(
                              '$liveCommentsCount notes & reflections',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textLight,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Mark as Done / Pending
            AppPrimaryButton(
              label: isDone ? 'Mark as Pending' : 'Mark as Done',
              icon: isDone ? Icons.undo_rounded : Icons.check_circle_rounded,
              onPressed: () {
                ref.read(plannerActionsProvider).toggleTaskDone(currentTask);
              },
            ),

            const SizedBox(height: 12),

            // Edit & Delete Outlined Buttons
            Row(
              children: [
                Expanded(
                  child: AppOutlineButton(
                    label: 'Edit',
                    icon: Icons.edit_outlined,
                    onPressed: () => widget.onEdit(currentTask),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppDangerButton(
                    label: 'Delete',
                    onPressed: () => _confirmDelete(currentTask),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primaryBlue),
        const SizedBox(width: 12),
        Text(label, style: AppTypography.bodyMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
