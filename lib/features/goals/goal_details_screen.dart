import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/widgets/progress_bar.dart';
import '../../domain/models/goal_model.dart';
import '../../domain/models/task_model.dart';
import '../../providers/app_providers.dart';

class GoalDetailsScreen extends ConsumerStatefulWidget {
  final GoalItem goal;
  final VoidCallback onBack;
  final ValueChanged<GoalItem> onEditGoal;
  final VoidCallback onAddTaskForGoal;
  final ValueChanged<TaskItem> onOpenTaskDetails;

  const GoalDetailsScreen({
    super.key,
    required this.goal,
    required this.onBack,
    required this.onEditGoal,
    required this.onAddTaskForGoal,
    required this.onOpenTaskDetails,
  });

  @override
  ConsumerState<GoalDetailsScreen> createState() => _GoalDetailsScreenState();
}

class _GoalDetailsScreenState extends ConsumerState<GoalDetailsScreen> {
  Future<void> _changeTargetDate(GoalItem currentGoal) async {
    final initial = DateTimeUtils.parseStorageDate(currentGoal.targetDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      final storageDate = DateTimeUtils.toStorageDate(picked);
      await ref
          .read(plannerActionsProvider)
          .saveGoal(currentGoal.copyWith(targetDate: storageDate));
    }
  }

  Future<void> _deleteGoalNow(GoalItem goal) async {
    await ref.read(plannerActionsProvider).deleteGoal(goal);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 1),
        content: Text('Deleted "${goal.title}"'),
        backgroundColor: AppColors.textNavy,
      ),
    );
    widget.onBack();
  }

  void _confirmDelete(GoalItem currentGoal) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppTheme.cardBorderRadius),
        title: const Text('Delete Goal', style: AppTypography.heading3),
        content: Text(
          'Are you sure you want to delete "${currentGoal.title}"? Associated tasks will be kept.',
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.dueRed),
            onPressed: () {
              Navigator.pop(ctx);
              _deleteGoalNow(currentGoal);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goalsAsync = ref.watch(goalsProvider(widget.goal.ownerUserId));
    final currentGoal = goalsAsync.valueOrNull?.firstWhere(
          (g) => g.id == widget.goal.id,
          orElse: () => widget.goal,
        ) ??
        widget.goal;

    final tasksAsync = ref.watch(tasksProvider(currentGoal.ownerUserId));
    final goalTasks = (tasksAsync.valueOrNull ?? [])
        .where((t) => t.goalId == currentGoal.id)
        .toList();

    final iconItem = AppIcons.getByKey(currentGoal.iconKey);
    final completedCount = goalTasks.where((t) => t.isDone).length;
    final totalCount = goalTasks.length;
    final progress = totalCount > 0 ? (completedCount / totalCount) : 0.0;
    final percentage = (progress * 100).toInt();

    return Scaffold(
      backgroundColor: AppColors.bgGradientStart,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: const Text('Goal Details'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onSelected: (val) {
              if (val == 'edit') {
                widget.onEditGoal(currentGoal);
              } else if (val == 'change_date') {
                _changeTargetDate(currentGoal);
              } else if (val == 'delete') {
                _confirmDelete(currentGoal);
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
                    Text('Edit Goal'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'change_date',
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded,
                        size: 18, color: AppColors.primaryBlue),
                    SizedBox(width: 8),
                    Text('Change Target Date'),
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
                    Text('Delete Goal',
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
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          children: [
            // Header Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                children: [
                  IconTile(
                    icon: iconItem.icon,
                    backgroundColor: iconItem.bg,
                    iconColor: iconItem.fg,
                    size: 58,
                    iconSize: 26,
                    isCircle: true,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    currentGoal.title,
                    textAlign: TextAlign.center,
                    style: AppTypography.heading2,
                  ),
                  if (currentGoal.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      currentGoal.description,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMuted,
                    ),
                  ],
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => _changeTargetDate(currentGoal),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 13,
                            color: AppColors.primaryBlue,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Target Date: ${DateTimeUtils.formatDisplayDate(currentGoal.targetDate)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textNavy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.edit_outlined,
                            size: 12,
                            color: AppColors.textLight,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$completedCount of $totalCount tasks done',
                        style: AppTypography.caption.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$percentage%',
                        style: AppTypography.caption.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.doneGreenDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AppProgressBar(
                    progress: progress,
                    height: 8,
                    trackColor: AppColors.primaryBlueLight,
                    fillColor: AppColors.doneGreen,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Tasks Strip Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueLight.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tasks for this Goal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.heading3,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: widget.onAddTaskForGoal,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add, size: 14, color: Colors.white),
                          SizedBox(width: 2),
                          Text(
                            'Add',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            if (goalTasks.isEmpty)
              const EmptyStateWidget(
                title: 'No tasks assigned yet',
                message: 'Tap "+ Add Task" below to link a task to this goal.',
              )
            else
              ...goalTasks.map((task) {
                final tIcon = AppIcons.getByKey(task.iconKey);

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cardWhite,
                    borderRadius: AppTheme.cardBorderRadius,
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Row(
                    children: [
                      // Status Check Circle
                      GestureDetector(
                        onTap: () => ref
                            .read(plannerActionsProvider)
                            .toggleTaskDone(task),
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: task.isDone
                                ? AppColors.doneGreen
                                : Colors.transparent,
                            border: Border.all(
                              color: task.isDone
                                  ? AppColors.doneGreen
                                  : AppColors.circleOutline,
                              width: 2,
                            ),
                          ),
                          child: task.isDone
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 15,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconTile(
                        icon: tIcon.icon,
                        backgroundColor: tIcon.bg,
                        iconColor: tIcon.fg,
                        size: 36,
                        iconSize: 17,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => widget.onOpenTaskDetails(task),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                task.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.heading3.copyWith(
                                  fontSize: 13.5,
                                  decoration: task.isDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              Text(
                                task.time,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.primaryBlue,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: task.isDone
                              ? AppColors.doneGreenLight
                              : AppColors.dueRedLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          task.isDone ? 'Done' : 'Due',
                          style: AppTypography.caption.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: task.isDone
                                ? AppColors.doneGreenDark
                                : AppColors.dueRedDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),

            const SizedBox(height: 20),

            // Bottom Buttons: Add Task, Edit Goal, Delete Goal (overflow-free!)
            AppPrimaryButton(
              label: '+ Add Task',
              onPressed: widget.onAddTaskForGoal,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: AppOutlineButton(
                    label: 'Edit Goal',
                    icon: Icons.edit_outlined,
                    onPressed: () => widget.onEditGoal(currentGoal),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppDangerButton(
                    label: 'Delete Goal',
                    onPressed: () => _confirmDelete(currentGoal),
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
}
