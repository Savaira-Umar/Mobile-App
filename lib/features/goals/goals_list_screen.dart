import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_icons.dart';
import '../../core/constants/app_users.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/conflict_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/goal_card.dart';
import '../../domain/models/goal_model.dart';
import '../../providers/app_providers.dart';

class GoalsListScreen extends ConsumerWidget {
  final ValueChanged<GoalItem> onOpenGoal;
  final VoidCallback onAddGoal;

  const GoalsListScreen({
    super.key,
    required this.onOpenGoal,
    required this.onAddGoal,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeUserId =
        ref.watch(authProvider).activeUserId ?? AppUsers.savairaUid;
    final goalsAsync = ref.watch(goalsProvider(activeUserId));
    final profile = ref.watch(profileProvider(activeUserId)).valueOrNull;
    final ownerName =
        profile?.displayName ?? AppUsers.defaultDisplayName(activeUserId);

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        children: [
          // Header Row: "My Goals 🎯", Subtitle & Round Blue "+" Button
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Goals 🎯',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.heading1.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Dream • Plan • Achieve',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onAddGoal,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    gradient: AppColors.primaryButtonGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x333B6FE0),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          goalsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, _) => EmptyStateWidget(
              title: 'Could not load goals',
              message: err.toString(),
            ),
            data: (goals) {
              if (goals.isEmpty) {
                return const EmptyStateWidget(
                  title: 'No goals yet',
                  message: 'Tap the + button to set a meaningful goal.',
                );
              }
              return Column(
                children: goals.map((goal) {
                  final iconItem = AppIcons.getByKey(goal.iconKey);
                  return Column(
                    children: [
                      if (goal.hasConflict)
                        ConflictCard(
                          itemTitle: goal.title,
                          summaryText:
                              'Goal edited offline in two places. Choose which version to keep:',
                          onKeepMine: () => ref
                              .read(plannerActionsProvider)
                              .resolveGoalConflict(goal, keepMine: true),
                          onKeepTheirs: () => ref
                              .read(plannerActionsProvider)
                              .resolveGoalConflict(goal, keepMine: false),
                        ),
                      GoalCard(
                        title: goal.title,
                        description: goal.description,
                        targetDate:
                            DateTimeUtils.formatDisplayDate(goal.targetDate),
                        icon: iconItem.icon,
                        iconBg: iconItem.bg,
                        iconFg: iconItem.fg,
                        completedTasks: goal.completedTasks,
                        totalTasks: goal.totalTasks,
                        ownerLabel: ownerName,
                        onTap: () => onOpenGoal(goal),
                      ),
                    ],
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
