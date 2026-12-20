import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_icons.dart';
import '../../core/constants/app_users.dart';
import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/quantity_detector.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/conflict_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/progress_bar.dart';
import '../../core/widgets/progress_ring.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/sync_badge.dart';
import '../../core/widgets/task_card.dart';
import '../../core/widgets/task_cross_sheet.dart';
import '../../domain/models/task_model.dart';
import '../../providers/app_providers.dart';

class TodayScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenProfile;
  final VoidCallback onViewAllTasks;
  final VoidCallback onOpenWeeklyPlan;
  final ValueChanged<TaskItem> onOpenTaskDetails;
  final VoidCallback onAddTask;
  final VoidCallback onOpenNightReview;
  final ValueChanged<TaskItem>? onOpenComments;

  const TodayScreen({
    super.key,
    required this.onOpenNotifications,
    required this.onOpenProfile,
    required this.onViewAllTasks,
    required this.onOpenWeeklyPlan,
    required this.onOpenTaskDetails,
    required this.onAddTask,
    required this.onOpenNightReview,
    this.onOpenComments,
  });

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  bool _didRunDailyPrep = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _runDailyPrepOnce();
    });
  }

  Future<void> _runDailyPrepOnce() async {
    if (_didRunDailyPrep || !mounted) return;
    _didRunDailyPrep = true;
    final activeUserId = ref.read(authProvider).activeUserId;
    if (activeUserId == null) return;
    final todayKey = DateTimeUtils.todayStorageDate();
    final actions = ref.read(plannerActionsProvider);
    try {
      await actions.ensureDailyInstancesForDate(activeUserId, todayKey);
      final shiftedCount = await actions.autoRolloverMissedTasks(activeUserId);
      if (shiftedCount > 0 && mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 3),
              content: Text(
                '$shiftedCount unfinished task${shiftedCount > 1 ? 's' : ''} auto-shifted to today.',
              ),
              backgroundColor: AppColors.primaryBlueDark,
            ),
          );
      }
    } catch (_) {}
  }

  Future<void> _handleCrossTap(BuildContext context, TaskItem task) async {
    final result = await TaskCrossSheet.show(
      context,
      taskTitle: task.title,
      currentDate: task.date,
    );
    if (result == null || !mounted) return;
    final actions = ref.read(plannerActionsProvider);

    if (result.action == TaskCrossAction.delete) {
      await actions.deleteTask(task);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            content: Text('Deleted "${task.title}"'),
            backgroundColor: AppColors.textNavy,
            action: SnackBarAction(
              label: 'Undo',
              textColor: AppColors.primaryBlueLight,
              onPressed: () => actions.saveTask(task.copyWith(deleted: false)),
            ),
          ),
        );
    } else if (result.targetDate != null) {
      await actions.shiftTaskToDate(task, result.targetDate!);
      if (!context.mounted) return;
      final label = DateTimeUtils.formatDisplayDate(result.targetDate!);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            content: Text('Shifted to $label'),
            backgroundColor: AppColors.primaryBlueDark,
            action: SnackBarAction(
              label: 'Undo',
              textColor: Colors.white,
              onPressed: () => actions.saveTask(task),
            ),
          ),
        );
    }
  }

  VoidCallback get onOpenNotifications => widget.onOpenNotifications;
  VoidCallback get onOpenProfile => widget.onOpenProfile;
  VoidCallback get onViewAllTasks => widget.onViewAllTasks;
  VoidCallback get onOpenWeeklyPlan => widget.onOpenWeeklyPlan;
  ValueChanged<TaskItem> get onOpenTaskDetails => widget.onOpenTaskDetails;
  VoidCallback get onAddTask => widget.onAddTask;
  VoidCallback get onOpenNightReview => widget.onOpenNightReview;
  ValueChanged<TaskItem>? get onOpenComments => widget.onOpenComments;

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 12) return 'Good Morning!';
    if (hour >= 12 && hour < 17) return 'Good Afternoon!';
    if (hour >= 17 && hour < 21) return 'Good Evening!';
    return 'Good Night!';
  }

  bool _isNightTime() {
    final hour = DateTime.now().hour;
    return hour < 5 || hour >= 20;
  }

  ImageProvider? _avatarImage(String? base64Str, String? filePath) {
    if (base64Str != null && base64Str.isNotEmpty) {
      try {
        return MemoryImage(base64Decode(base64Str));
      } catch (_) {}
    }
    if (filePath != null && filePath.isNotEmpty && File(filePath).existsSync()) {
      return FileImage(File(filePath));
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final activeUserId = auth.activeUserId ?? AppUsers.savairaUid;
    final profileAsync = ref.watch(profileProvider(activeUserId));
    final tasksAsync = ref.watch(tasksProvider(activeUserId));
    final syncStatus = ref.watch(syncStatusProvider).valueOrNull ?? SyncStatus.synced;

    final profile = profileAsync.valueOrNull;
    final displayName =
        profile?.displayName ?? AppUsers.defaultDisplayName(activeUserId);
    final avatarImage = _avatarImage(profile?.avatarBase64, profile?.avatarPath);
    final initialLetter =
        displayName.isNotEmpty ? displayName[0].toUpperCase() : 'S';

    final now = DateTime.now();
    final todayKey = DateTimeUtils.toStorageDate(now);
    final dateStr = DateFormat('d MMM yyyy').format(now);
    final weekdayStr = DateFormat('EEE').format(now);

    final allTasks = tasksAsync.valueOrNull ?? [];
    final todayTasks = allTasks.where((t) => t.date == todayKey).toList();
    final dailyMustDoTasks = todayTasks.where((t) => t.isDaily).toList();
    final regularTodayTasks = todayTasks.where((t) => !t.isDaily).toList();

    final completedCount = todayTasks.where((t) => t.isDone).length;
    final totalCount = todayTasks.length;
    final progress = totalCount > 0 ? (completedCount / totalCount) : 0.0;
    final totalPlannedMinutes = todayTasks.fold<int>(
      0,
      (sum, t) => sum + (t.durationMinutes ?? 0),
    );

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        children: [
          // Top Bar: Avatar + Sync Badge (left), Date + Bell (right)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: onOpenProfile,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueLight,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primaryBlue,
                          width: 1.5,
                        ),
                        image: avatarImage != null
                            ? DecorationImage(
                                image: avatarImage,
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: avatarImage != null
                          ? null
                          : Center(
                              child: Text(
                                initialLetter,
                                style: const TextStyle(
                                  fontFamily: AppTypography.fontUi,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryBlue,
                                ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SyncBadge(
                    status: syncStatus,
                    onTap: onOpenProfile,
                  ),
                ],
              ),

              // Date Pill & Bell Icon
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: GestureDetector(
                        onTap: onOpenWeeklyPlan,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cardWhite,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  AppColors.borderSubtle.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.calendar_month_rounded,
                                size: 15,
                                color: AppColors.primaryBlue,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dateStr,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.caption.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textNavy,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      weekdayStr,
                                      style: AppTypography.caption.copyWith(
                                        fontSize: 10,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: onOpenNotifications,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.cardWhite,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.borderSubtle.withValues(alpha: 0.6),
                          ),
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          size: 18,
                          color: AppColors.textNavy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Greeting Row with Sun/Moon Illustration
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getGreeting(),
                      style: AppTypography.caption.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$displayName 😊',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.heading1,
                    ),
                  ],
                ),
              ),
              Opacity(
                opacity: 0.9,
                child: SvgPicture.asset(
                  _isNightTime() ? AssetPaths.moonCloud : AssetPaths.sunCloud,
                  width: 68,
                  height: 54,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Progress Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: AppTheme.cardBorderRadius,
              boxShadow: AppTheme.cardShadow,
              border: Border.all(
                color: AppColors.borderSubtle.withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              children: [
                ProgressRing(
                  completed: completedCount,
                  total: totalCount,
                  size: 68,
                  strokeWidth: 6.5,
                  progressColor: AppColors.primaryBlue,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Today's Progress",
                        style: AppTypography.heading3,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$completedCount of $totalCount tasks completed',
                        style: AppTypography.bodyMuted.copyWith(fontSize: 12),
                      ),
                      if (totalPlannedMinutes > 0) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Planned: ${QuantityDetector.formatDuration(totalPlannedMinutes)}',
                          style: AppTypography.caption.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF3F51B5),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      AppProgressBar(
                        progress: progress,
                        height: 6,
                        trackColor: AppColors.primaryBlueLight,
                        fillColor: AppColors.doneGreen,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Daily Must-Do Section (separate from regular tasks)
          if (dailyMustDoTasks.isNotEmpty) ...[
            const SectionHeader(
              title: 'Daily Must-Do',
            ),
            const SizedBox(height: 8),
            ...dailyMustDoTasks.map((task) => _buildTaskTile(
                  context,
                  task,
                  displayName,
                )),
            const SizedBox(height: 12),
          ],

          // Today's Tasks Section Header
          SectionHeader(
            title: "Today's Tasks",
            actionLabel: 'View All',
            onActionTap: onViewAllTasks,
          ),

          const SizedBox(height: 8),

          if (tasksAsync.isLoading && todayTasks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (tasksAsync.hasError && todayTasks.isEmpty)
            EmptyStateWidget(
              title: 'Sync Permission Issue',
              message: tasksAsync.error.toString(),
            )
          else if (regularTodayTasks.isEmpty && dailyMustDoTasks.isEmpty)
            const EmptyStateWidget(
              title: 'No tasks for today',
              message: 'Tap "+ Add Task" below to plan your day.',
            )
          else if (regularTodayTasks.isEmpty)
            const EmptyStateWidget(
              title: 'All caught up on extra tasks',
              message: 'Your Daily Must-Do items are shown above.',
            )
          else
            ...regularTodayTasks.map((task) => _buildTaskTile(
                  context,
                  task,
                  displayName,
                )),

          const SizedBox(height: 14),

          // Night Review Card Button
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueLight.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.primaryBlueBorder.withValues(alpha: 0.5),
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onOpenNightReview,
                borderRadius: BorderRadius.circular(18),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryBlue,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.nightlight_round,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Night Review',
                            style: AppTypography.heading3.copyWith(
                              fontSize: 14,
                              color: AppColors.primaryBlueDark,
                            ),
                          ),
                          Text(
                            'Reflect and record your day',
                            style: AppTypography.caption.copyWith(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.primaryBlue,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),

          AppPrimaryButton(
            label: '+ Add Task',
            onPressed: onAddTask,
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildTaskTile(
    BuildContext context,
    TaskItem task,
    String displayName,
  ) {
    final iconItem = AppIcons.getByKey(task.iconKey);
    final liveComments =
        ref.watch(commentsProvider(task.id)).valueOrNull?.length ??
            task.commentCount;
    final actions = ref.read(plannerActionsProvider);

    return Column(
      children: [
        if (task.hasConflict)
          ConflictCard(
            itemTitle: task.title,
            summaryText:
                'Edited on two devices while offline. Choose which version to keep:',
            onKeepMine: () => actions.resolveTaskConflict(task, keepMine: true),
            onKeepTheirs: () =>
                actions.resolveTaskConflict(task, keepMine: false),
          ),
        TaskCard(
          title: task.title,
          description: task.description,
          time: task.time,
          icon: iconItem.icon,
          iconBg: iconItem.bg,
          iconFg: iconItem.fg,
          isDone: task.isDone,
          isDue: task.isDue,
          isDaily: task.isDaily,
          isShifted: task.isShifted,
          isAutoShifted: task.isAutoShifted,
          needsTimeSelection: task.needsTimeSelection,
          assignedByLabel: task.assignedByName,
          durationMinutes: task.durationMinutes,
          targetCount: task.targetCount,
          completedCount: task.completedCount,
          unitLabel: task.unitLabel,
          commentCount: liveComments,
          ownerLabel: displayName,
          onTap: () => onOpenTaskDetails(task),
          onToggleDone: () => actions.toggleTaskDone(task),
          onCrossTap: () => _handleCrossTap(context, task),
          onCommentTap: () => onOpenComments?.call(task),
          onUpdateCount: task.hasQuantity
              ? (val) => actions.updateTaskCount(task, val)
              : null,
          onShiftRemaining: task.hasQuantity
              ? () async {
                  await actions.shiftRemainingQuantity(task);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      SnackBar(
                        duration: const Duration(seconds: 2),
                        content: Text(
                          'Shifted ${task.remainingCount} remaining to tomorrow.',
                        ),
                        backgroundColor: AppColors.primaryBlueDark,
                      ),
                    );
                }
              : null,
        ),
      ],
    );
  }
}
