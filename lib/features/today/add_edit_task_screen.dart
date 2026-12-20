import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_icons.dart';
import '../../core/constants/app_users.dart';
import '../../core/constants/auto_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/quantity_detector.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/icon_picker_dialog.dart';
import '../../core/widgets/icon_tile.dart';
import '../../domain/models/task_model.dart';
import '../../providers/app_providers.dart';

class AddEditTaskScreen extends ConsumerStatefulWidget {
  final TaskItem? initialTask;
  final String? initialGoalId;
  final DateTime? initialDate;
  final VoidCallback onBack;

  const AddEditTaskScreen({
    super.key,
    this.initialTask,
    this.initialGoalId,
    this.initialDate,
    required this.onBack,
  });

  @override
  ConsumerState<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends ConsumerState<AddEditTaskScreen> {
  late TextEditingController _titleController;
  late TextEditingController _descController;
  late String _selectedIconKey;
  bool _isManualIconSelected = false;

  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  bool _reminderEnabled = true;
  int _reminderMinutes = 5;
  String? _selectedGoalId;

  // Extended planning fields
  bool _isDaily = false;
  int? _durationMinutes;
  bool _quantityEnabled = false;
  bool _quantityManuallyTouched = false;
  bool _durationManuallyTouched = false;
  late TextEditingController _targetCountController;
  late TextEditingController _unitController;

  final List<AppIconItem> _primaryGridIcons = AppIcons.primaryIcons;

  @override
  void initState() {
    super.initState();
    final task = widget.initialTask;
    _titleController = TextEditingController(text: task?.title ?? '');
    _descController = TextEditingController(text: task?.description ?? '');
    _selectedIconKey = task?.iconKey ?? 'book';
    _isManualIconSelected = task != null;

    _isDaily = task?.isDaily ?? false;
    _durationMinutes = task?.durationMinutes;
    _durationManuallyTouched = task != null;
    _quantityEnabled = task?.hasQuantity ?? false;
    _quantityManuallyTouched = task != null;
    _targetCountController = TextEditingController(
      text: task?.targetCount?.toString() ?? '',
    );
    _unitController = TextEditingController(text: task?.unitLabel ?? '');

    _selectedDate = task != null
        ? DateTimeUtils.parseStorageDate(task.date)
        : (widget.initialDate ?? DateTime.now());
    _selectedTime = task != null
        ? DateTimeUtils.parseTimeOfDay(task.time)
        : TimeOfDay.now().replacing(minute: 0);
    final activeUserId =
        ref.read(authProvider).activeUserId ?? AppUsers.savairaUid;
    final savedDefaultOffset =
        ref.read(settingsProvider(activeUserId)).valueOrNull?.defaultReminderOffset ?? 5;
    _reminderMinutes = (task != null && task.reminderMinutes >= 0)
        ? task.reminderMinutes
        : savedDefaultOffset;
    _reminderEnabled = task != null ? task.reminderMinutes >= 0 : true;
    _selectedGoalId = task?.goalId ?? widget.initialGoalId;

    _titleController.addListener(_onTitleChanged);
  }

  @override
  void dispose() {
    _titleController.removeListener(_onTitleChanged);
    _titleController.dispose();
    _descController.dispose();
    _targetCountController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _onTitleChanged() {
    final text = _titleController.text;
    bool needsRebuild = false;

    if (!_isManualIconSelected) {
      final autoKey = AutoIcons.matchTitle(text);
      if (autoKey != _selectedIconKey) {
        _selectedIconKey = autoKey;
        needsRebuild = true;
      }
    }

    if (!_quantityManuallyTouched) {
      final detected = QuantityDetector.detectFromTitle(text);
      if (detected != null) {
        _quantityEnabled = true;
        _targetCountController.text = detected.count.toString();
        _unitController.text = detected.unit;
        needsRebuild = true;
      }
    }

    if (!_durationManuallyTouched) {
      final detectedMins = QuantityDetector.detectDurationMinutes(text);
      if (detectedMins != null && detectedMins != _durationMinutes) {
        _durationMinutes = detectedMins;
        needsRebuild = true;
      }
    }

    if (needsRebuild && mounted) {
      setState(() {});
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryBlue,
              onPrimary: Colors.white,
              surface: AppColors.cardWhite,
              onSurface: AppColors.textNavy,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryBlue,
              onPrimary: Colors.white,
              surface: AppColors.cardWhite,
              onSurface: AppColors.textNavy,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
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
            content: Text('Please enter a task title.'),
            backgroundColor: AppColors.dueRed,
          ),
        );
      return;
    }

    final activeUserId =
        ref.read(authProvider).activeUserId ?? AppUsers.savairaUid;
    final goals = ref.read(goalsProvider(activeUserId)).valueOrNull ?? [];
    String? goalTitle;
    if (_selectedGoalId != null) {
      for (final g in goals) {
        if (g.id == _selectedGoalId) {
          goalTitle = g.title;
          break;
        }
      }
    }

    final formattedTime = _selectedTime.format(context);
    final storageDate = DateTimeUtils.toStorageDate(_selectedDate);
    final now = DateTime.now();

    final parsedTarget = _quantityEnabled
        ? int.tryParse(_targetCountController.text.trim())
        : null;
    final cleanUnit =
        _quantityEnabled ? _unitController.text.trim() : null;

    final task = TaskItem(
      id: widget.initialTask?.id ?? 'task_${now.millisecondsSinceEpoch}',
      title: title,
      description: _descController.text.trim(),
      time: formattedTime,
      date: storageDate,
      iconKey: _selectedIconKey,
      reminderMinutes: _reminderEnabled ? _reminderMinutes : -1,
      goalId: _selectedGoalId,
      goalTitle: goalTitle,
      isDone: widget.initialTask?.isDone ?? false,
      isDue: widget.initialTask?.isDue ?? false,
      commentCount: widget.initialTask?.commentCount ?? 0,
      isDaily: _isDaily,
      dailyTemplateId: widget.initialTask?.dailyTemplateId,
      durationMinutes: _durationMinutes,
      targetCount: (parsedTarget != null && parsedTarget > 0) ? parsedTarget : null,
      completedCount: widget.initialTask?.completedCount ?? 0,
      unitLabel: (cleanUnit != null && cleanUnit.isNotEmpty) ? cleanUnit : null,
      shiftedFromDate: widget.initialTask?.shiftedFromDate,
      isAutoShifted: widget.initialTask?.isAutoShifted ?? false,
      isSkipped: widget.initialTask?.isSkipped ?? false,
      assignedByUserId: widget.initialTask?.assignedByUserId,
      assignedByName: widget.initialTask?.assignedByName,
      needsTimeSelection: false,
      ownerUserId: widget.initialTask?.ownerUserId ?? activeUserId,
      createdAt: widget.initialTask?.createdAt ?? now,
      updatedAt: now,
      updatedBy: activeUserId,
      version: (widget.initialTask?.version ?? 0) + 1,
    );

    await ref.read(plannerActionsProvider).saveTask(task);
    if (!mounted) return;
    widget.onBack();
  }

  Future<void> _handleDelete() async {
    final task = widget.initialTask;
    if (task == null) return;
    await ref.read(plannerActionsProvider).deleteTask(task);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 1),
          content: Text('Deleted "${task.title}"'),
          backgroundColor: AppColors.textNavy,
        ),
      );
    widget.onBack();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialTask != null;
    final activeUserId =
        ref.watch(authProvider).activeUserId ?? AppUsers.savairaUid;
    final goals = ref.watch(goalsProvider(activeUserId)).valueOrNull ?? [];

    return Scaffold(
      backgroundColor: AppColors.bgGradientStart,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: Text(isEditing ? 'Edit Task' : 'Add Task'),
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            // Title Input
            const Text('Task Title', style: AppTypography.caption),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                hintText: 'e.g. Read English, Coding, Walk...',
                prefixIcon: Icon(
                  Icons.edit_outlined,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Short Description Input
            const Text('Short Description (Optional)',
                style: AppTypography.caption),
            const SizedBox(height: 6),
            TextField(
              controller: _descController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Add details or context for this task...',
              ),
            ),

            const SizedBox(height: 20),

            // Icon Grid Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Choose Icon', style: AppTypography.heading3),
                if (!_isManualIconSelected)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.doneGreenLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Auto-detected',
                      style: AppTypography.caption.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.doneGreenDark,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 12,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.0,
              ),
              itemBuilder: (context, index) {
                if (index < _primaryGridIcons.length) {
                  final item = _primaryGridIcons[index];
                  final isSelected = item.key == _selectedIconKey;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedIconKey = item.key;
                        _isManualIconSelected = true;
                      });
                    },
                    child: IconTile(
                      icon: item.icon,
                      backgroundColor: item.bg,
                      iconColor: item.fg,
                      size: 50,
                      iconSize: 22,
                      isSelected: isSelected,
                    ),
                  );
                } else {
                  return GestureDetector(
                    onTap: () async {
                      final picked = await IconPickerDialog.show(
                        context,
                        _selectedIconKey,
                      );
                      if (picked != null) {
                        setState(() {
                          _selectedIconKey = picked.key;
                          _isManualIconSelected = true;
                        });
                      }
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: AppTheme.tileBorderRadius,
                        border: Border.all(
                          color: AppColors.borderSubtle,
                          width: 1,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.more_horiz_rounded,
                          color: AppColors.textMuted,
                          size: 26,
                        ),
                      ),
                    ),
                  );
                }
              },
            ),

            const SizedBox(height: 20),

            // Date & Time Selectors Row
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Select Date', style: AppTypography.caption),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: AppTheme.inputBorderRadius,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cardWhite,
                            borderRadius: AppTheme.inputBorderRadius,
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 15,
                                color: AppColors.primaryBlue,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  DateFormat('d MMM yyyy').format(_selectedDate),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.body.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Select Time', style: AppTypography.caption),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _pickTime,
                        borderRadius: AppTheme.inputBorderRadius,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cardWhite,
                            borderRadius: AppTheme.inputBorderRadius,
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.access_time_rounded,
                                size: 15,
                                color: AppColors.primaryBlue,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _selectedTime.format(context),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.body.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Daily Must-Do Toggle
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.repeat_rounded,
                          size: 18,
                          color: Color(0xFF2E7D32),
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Daily Must-Do',
                                  style: AppTypography.heading3),
                              Text(
                                'Auto-repeats every day',
                                style: AppTypography.bodyMuted,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _isDaily,
                    activeTrackColor: const Color(0xFF2E7D32),
                    onChanged: (val) => setState(() => _isDaily = val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Duration / Time-block Planning
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: 18,
                        color: AppColors.primaryBlue,
                      ),
                      SizedBox(width: 8),
                      Text('Duration (Day Planning)',
                          style: AppTypography.heading3),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildDurationChip('None', null),
                      _buildDurationChip('15m', 15),
                      _buildDurationChip('20m', 20),
                      _buildDurationChip('30m', 30),
                      _buildDurationChip('1h', 60),
                      _buildDurationChip('2h', 120),
                      _buildDurationChip('3h', 180),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Quantity / Counter Goal (e.g. Drink 5 glass water)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.tag_rounded,
                              size: 18,
                              color: AppColors.primaryBlue,
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text('Track Quantity / Count',
                                  style: AppTypography.heading3),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: _quantityEnabled,
                        activeTrackColor: AppColors.primaryBlue,
                        onChanged: (val) {
                          setState(() {
                            _quantityManuallyTouched = true;
                            _quantityEnabled = val;
                          });
                        },
                      ),
                    ],
                  ),
                  if (_quantityEnabled) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _targetCountController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Target',
                              hintText: '5',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _unitController,
                            decoration: const InputDecoration(
                              labelText: 'Unit (optional)',
                              hintText: 'glass, pages...',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Reminder Toggle & Offset choices
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.notifications_active_outlined,
                              size: 18,
                              color: AppColors.primaryBlue,
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text('Task Reminder',
                                  style: AppTypography.heading3),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: _reminderEnabled,
                        activeTrackColor: AppColors.primaryBlue,
                        onChanged: (val) {
                          setState(() {
                            _reminderEnabled = val;
                          });
                        },
                      ),
                    ],
                  ),
                  if (_reminderEnabled) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildReminderChip('At task time', 0),
                        _buildReminderChip('5 min before', 5),
                        _buildReminderChip('10 min before', 10),
                        _buildReminderChip('15 min before', 15),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Related Goal (Optional)
            const Text('Related Goal (Optional)', style: AppTypography.caption),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.inputBorderRadius,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String?>(
                  value: goals.any((g) => g.id == _selectedGoalId)
                      ? _selectedGoalId
                      : null,
                  isExpanded: true,
                  hint: const Text('None / Standalone Task',
                      style: AppTypography.bodyMuted),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('None / Standalone Task'),
                    ),
                    ...goals.map(
                      (g) => DropdownMenuItem<String?>(
                        value: g.id,
                        child: Text(
                          g.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedGoalId = val;
                    });
                  },
                ),
              ),
            ),

            const SizedBox(height: 28),

            // Save Task Button
            AppPrimaryButton(
              label: isEditing ? 'Save Changes' : 'Save Task',
              icon: Icons.check_rounded,
              onPressed: _handleSave,
            ),

            if (isEditing) ...[
              const SizedBox(height: 12),
              AppDangerButton(
                label: 'Delete Task',
                onPressed: _handleDelete,
              ),
            ],

            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _buildDurationChip(String label, int? minutes) {
    final isSelected = _durationMinutes == minutes;
    return GestureDetector(
      onTap: () {
        setState(() {
          _durationManuallyTouched = true;
          _durationMinutes = minutes;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlue : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryBlue : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textNavy,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }

  Widget _buildReminderChip(String label, int minutes) {
    final isSelected = _reminderMinutes == minutes;

    return GestureDetector(
      onTap: () {
        setState(() {
          _reminderMinutes = minutes;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlue : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryBlue : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textNavy,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}
