import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_icons.dart';
import '../../core/constants/app_users.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/task_card.dart';
import '../../domain/models/task_model.dart';
import '../../providers/app_providers.dart';

class WeeklyPlanScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<TaskItem> onOpenTaskDetails;
  final ValueChanged<DateTime> onAddTask;
  final ValueChanged<TaskItem>? onOpenComments;

  const WeeklyPlanScreen({
    super.key,
    required this.onBack,
    required this.onOpenTaskDetails,
    required this.onAddTask,
    this.onOpenComments,
  });

  @override
  ConsumerState<WeeklyPlanScreen> createState() => _WeeklyPlanScreenState();
}

class _WeeklyPlanScreenState extends ConsumerState<WeeklyPlanScreen> {
  DateTime _weekStart = DateTime.now().subtract(
    Duration(days: DateTime.now().weekday - 1),
  );
  int _selectedDayIndex = DateTime.now().weekday - 1;

  void _previousWeek() {
    setState(() {
      _weekStart = _weekStart.subtract(const Duration(days: 7));
    });
  }

  void _nextWeek() {
    setState(() {
      _weekStart = _weekStart.add(const Duration(days: 7));
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeUserId =
        ref.watch(authProvider).activeUserId ?? AppUsers.savairaUid;
    final tasksAsync = ref.watch(tasksProvider(activeUserId));

    final selectedDate = _weekStart.add(Duration(days: _selectedDayIndex));
    final selectedDateKey = DateTimeUtils.toStorageDate(selectedDate);
    final fullDayHeading = DateFormat('EEEE, d MMM').format(selectedDate);
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    final dayTasks = (tasksAsync.valueOrNull ?? [])
        .where((t) => t.date == selectedDateKey)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.bgGradientStart,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: const Text('Weekly Plan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded,
                color: AppColors.primaryBlue),
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime(2025),
                lastDate: DateTime(2030),
              );
              if (picked != null) {
                setState(() {
                  _weekStart =
                      picked.subtract(Duration(days: picked.weekday - 1));
                  _selectedDayIndex = picked.weekday - 1;
                });
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Week navigation header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    color: AppColors.primaryBlue,
                    onPressed: _previousWeek,
                  ),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${DateFormat('d MMM').format(_weekStart)} - ${DateFormat('d MMM yyyy').format(_weekStart.add(const Duration(days: 6)))}',
                          style: AppTypography.heading3.copyWith(fontSize: 14),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    color: AppColors.primaryBlue,
                    onPressed: _nextWeek,
                  ),
                ],
              ),
            ),

            // Overflow-free row of 7 weekday chips (Mon to Sun)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: List.generate(7, (i) {
                  final dayDate = _weekStart.add(Duration(days: i));
                  final isSelected = _selectedDayIndex == i;

                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedDayIndex = i;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryBlue
                              : AppColors.cardWhite,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryBlue
                                : AppColors.borderSubtle,
                          ),
                          boxShadow: isSelected ? AppTheme.buttonShadow : null,
                        ),
                        child: Column(
                          children: [
                            Text(
                              dayNames[i],
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: AppTypography.fontUi,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${dayDate.day}',
                              style: TextStyle(
                                fontFamily: AppTypography.fontUi,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textNavy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),

            const SizedBox(height: 16),

            // Selected Day Heading
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  fullDayHeading,
                  style: AppTypography.heading3.copyWith(
                    color: AppColors.primaryBlueDark,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Tasks List
            Expanded(
              child: dayTasks.isEmpty
                  ? const EmptyStateWidget(
                      title: 'No tasks for this day',
                      message: 'Tap "+ Add Task" below to add a task.',
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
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
                          onCommentTap: () => widget.onOpenComments?.call(task),
                        );
                      },
                    ),
            ),

            // Bottom + Add Task Button
            Padding(
              padding: const EdgeInsets.all(18),
              child: AppPrimaryButton(
                label: '+ Add Task',
                onPressed: () => widget.onAddTask(selectedDate),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
