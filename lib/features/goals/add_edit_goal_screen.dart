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
import '../../core/widgets/icon_tile.dart';
import '../../domain/models/goal_model.dart';
import '../../providers/app_providers.dart';

class AddEditGoalScreen extends ConsumerStatefulWidget {
  final GoalItem? initialGoal;
  final VoidCallback onBack;

  const AddEditGoalScreen({
    super.key,
    this.initialGoal,
    required this.onBack,
  });

  @override
  ConsumerState<AddEditGoalScreen> createState() => _AddEditGoalScreenState();
}

class _AddEditGoalScreenState extends ConsumerState<AddEditGoalScreen> {
  late TextEditingController _titleController;
  late TextEditingController _descController;
  late String _selectedIconKey;
  late DateTime _targetDate;

  final List<AppIconItem> _goalIcons = AppIcons.primaryIcons;

  @override
  void initState() {
    super.initState();
    final goal = widget.initialGoal;
    _titleController = TextEditingController(text: goal?.title ?? '');
    _descController = TextEditingController(text: goal?.description ?? '');
    _selectedIconKey = goal?.iconKey ?? 'book';
    _targetDate = goal != null
        ? DateTimeUtils.parseStorageDate(goal.targetDate)
        : DateTime.now().add(const Duration(days: 30));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickTargetDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _targetDate = picked;
      });
    }
  }

  Future<void> _handleSave() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 1),
            content: Text('Please enter a goal title.'),
            backgroundColor: AppColors.dueRed,
          ),
        );
      return;
    }

    final activeUserId =
        ref.read(authProvider).activeUserId ?? AppUsers.savairaUid;
    final storageDate = DateTimeUtils.toStorageDate(_targetDate);
    final now = DateTime.now();

    final goal = GoalItem(
      id: widget.initialGoal?.id ?? 'goal_${now.millisecondsSinceEpoch}',
      title: title,
      description: _descController.text.trim(),
      targetDate: storageDate,
      iconKey: _selectedIconKey,
      completedTasks: widget.initialGoal?.completedTasks ?? 0,
      totalTasks: widget.initialGoal?.totalTasks ?? 0,
      ownerUserId: widget.initialGoal?.ownerUserId ?? activeUserId,
      createdAt: widget.initialGoal?.createdAt ?? now,
      updatedAt: now,
      updatedBy: activeUserId,
      version: (widget.initialGoal?.version ?? 0) + 1,
    );

    await ref.read(plannerActionsProvider).saveGoal(goal);
    if (!mounted) return;
    widget.onBack();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialGoal != null;

    return Scaffold(
      backgroundColor: AppColors.bgGradientStart,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: Text(isEditing ? 'Edit Goal' : 'Add Goal'),
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            const Text('Goal Title', style: AppTypography.caption),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                hintText: 'e.g. Master Flutter, Daily Reading...',
                prefixIcon: Icon(
                  Icons.track_changes_rounded,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
              ),
            ),

            const SizedBox(height: 16),

            const Text('Description (Optional)', style: AppTypography.caption),
            const SizedBox(height: 6),
            TextField(
              controller: _descController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Why is this goal important to you?',
              ),
            ),

            const SizedBox(height: 20),

            const Text('Select Goal Icon', style: AppTypography.heading3),
            const SizedBox(height: 10),

            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _goalIcons.map((item) {
                final isSelected = item.key == _selectedIconKey;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedIconKey = item.key;
                    });
                  },
                  child: IconTile(
                    icon: item.icon,
                    backgroundColor: item.bg,
                    iconColor: item.fg,
                    size: 50,
                    iconSize: 22,
                    isCircle: true,
                    isSelected: isSelected,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            const Text('Target Completion Date', style: AppTypography.caption),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pickTargetDate,
              borderRadius: AppTheme.inputBorderRadius,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: AppTheme.inputBorderRadius,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        DateFormat('d MMM yyyy').format(_targetDate),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_drop_down_rounded,
                      color: AppColors.textLight,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),

            AppPrimaryButton(
              label: isEditing ? 'Save Goal Changes' : 'Create Goal',
              icon: Icons.check_rounded,
              onPressed: _handleSave,
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
