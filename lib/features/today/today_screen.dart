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
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/conflict_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/progress_bar.dart';
import '../../core/widgets/progress_ring.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/sync_badge.dart';
import '../../core/widgets/task_card.dart';
import '../../domain/models/task_model.dart';
import '../../providers/app_providers.dart';

class TodayScreen extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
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
    final completedCount = todayTasks.where((t) => t.isDone).length;
    final totalCount = todayTasks.length;
    final progress = totalCount > 0 ? (completedCount / totalCount) : 0.0;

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
          else if (todayTasks.isEmpty)
            const EmptyStateWidget(
              title: 'No tasks for today',
              message: 'Tap "+ Add Task" below to plan your day.',
            )
          else
            ...todayTasks.map((task) {
              final iconItem = AppIcons.getByKey(task.iconKey);
              final liveComments =
                  ref.watch(commentsProvider(task.id)).valueOrNull?.length ??
                      task.commentCount;

              return Column(
                children: [
                  if (task.hasConflict)
                    ConflictCard(
                      itemTitle: task.title,
                      summaryText:
                          'Edited on two devices while offline. Choose which version to keep:',
                      onKeepMine: () => ref
                          .read(plannerActionsProvider)
                          .resolveTaskConflict(task, keepMine: true),
                      onKeepTheirs: () => ref
                          .read(plannerActionsProvider)
                          .resolveTaskConflict(task, keepMine: false),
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
                    commentCount: liveComments,
                    ownerLabel: displayName,
                    onTap: () => onOpenTaskDetails(task),
                    onToggleDone: () =>
                        ref.read(plannerActionsProvider).toggleTaskDone(task),
                    onCommentTap: () => onOpenComments?.call(task),
                  ),
                ],
              );
            }),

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
}
