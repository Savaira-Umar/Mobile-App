import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_icons.dart';
import '../../core/constants/app_users.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/task_card.dart';
import '../../domain/models/task_model.dart';
import '../../providers/app_providers.dart';

class DailyPlanScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<TaskItem> onOpenTaskDetails;
  final ValueChanged<DateTime> onAddTask;
  final ValueChanged<TaskItem>? onOpenComments;

  const DailyPlanScreen({
    super.key,
    required this.onBack,
    required this.onOpenTaskDetails,
    required this.onAddTask,
    this.onOpenComments,
  });

  @override
  ConsumerState<DailyPlanScreen> createState() => _DailyPlanScreenState();
}

class _DailyPlanScreenState extends ConsumerState<DailyPlanScreen> {
  DateTime _currentDate = DateTime.now();

  void _previousDay() {
    setState(() {
      _currentDate = _currentDate.subtract(const Duration(days: 1));
    });
  }

  void _nextDay() {
    setState(() {
      _currentDate = _currentDate.add(const Duration(days: 1));
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _currentDate,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _currentDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeUserId =
        ref.watch(authProvider).activeUserId ?? AppUsers.savairaUid;
    final tasksAsync = ref.watch(tasksProvider(activeUserId));
    final dateKey = DateTimeUtils.toStorageDate(_currentDate);
    final dateDisplay = DateFormat('EEE, d MMM').format(_currentDate);

    final dayTasks = (tasksAsync.valueOrNull ?? [])
        .where((t) => t.date == dateKey)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.bgGradientStart,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: const Text('Daily Plan'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Date Selector Pill with arrows (overflow-safe)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    IconButton(
                      constraints:
                          const BoxConstraints(minWidth: 36, minHeight: 36),
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.chevron_left_rounded),
                      color: AppColors.primaryBlue,
                      onPressed: _previousDay,
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: _pickDate,
                        behavior: HitTestBehavior.opaque,
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.calendar_today_rounded,
                                  size: 15,
                                  color: AppColors.primaryBlue,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  dateDisplay,
                                  style: AppTypography.heading3
                                      .copyWith(fontSize: 15),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      constraints:
                          const BoxConstraints(minWidth: 36, minHeight: 36),
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.chevron_right_rounded),
                      color: AppColors.primaryBlue,
                      onPressed: _nextDay,
                    ),
                  ],
                ),
              ),
            ),

            // Tasks List
            Expanded(
              child: tasksAsync.isLoading && dayTasks.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : dayTasks.isEmpty
                      ? const EmptyStateWidget(
                          title: 'No tasks planned',
                          message:
                              'You have no tasks scheduled for this day yet.',
                        )
                      : ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          itemCount: dayTasks.length,
                          itemBuilder: (context, index) {
                            final task = dayTasks[index];
                            final iconItem = AppIcons.getByKey(task.iconKey);

                            return TaskCard(
                              title: task.title,
                              description: task.description,
                              time: task.time,
                              icon: iconItem.icon,
                              iconBg: iconItem.bg,
                              iconFg: iconItem.fg,
                              isDone: task.isDone,
                              isDue: task.isDue,
                              commentCount: task.commentCount,
                              onTap: () => widget.onOpenTaskDetails(task),
                              onToggleDone: () => ref
                                  .read(plannerActionsProvider)
                                  .toggleTaskDone(task),
                              onCommentTap: () =>
                                  widget.onOpenComments?.call(task),
                            );
                          },
                        ),
            ),

            // Bottom + Add Task Button
            Padding(
              padding: const EdgeInsets.all(18),
              child: AppPrimaryButton(
                label: '+ Add Task',
                onPressed: () => widget.onAddTask(_currentDate),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
