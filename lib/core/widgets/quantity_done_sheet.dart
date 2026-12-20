import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/date_time_utils.dart';

class QuantityDoneResult {
  final int completedCount;
  final String? remainingTargetDate; // YYYY-MM-DD when partial

  const QuantityDoneResult({
    required this.completedCount,
    this.remainingTargetDate,
  });
}

/// Clean bottom sheet triggered when tapping Tick (✓) on a quantity task.
/// Step 1: "How many did you complete?" (e.g., 1 of 2 certificates)
/// Step 2 (if partial): "When will you do the remaining X?" -> Tomorrow / Pick Date
class QuantityDoneSheet extends StatefulWidget {
  final String taskTitle;
  final String currentDate;
  final int targetCount;
  final int initialCompleted;
  final String? unitLabel;

  const QuantityDoneSheet({
    super.key,
    required this.taskTitle,
    required this.currentDate,
    required this.targetCount,
    required this.initialCompleted,
    this.unitLabel,
  });

  static Future<QuantityDoneResult?> show(
    BuildContext context, {
    required String taskTitle,
    required String currentDate,
    required int targetCount,
    int initialCompleted = 0,
    String? unitLabel,
  }) {
    return showModalBottomSheet<QuantityDoneResult>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => QuantityDoneSheet(
        taskTitle: taskTitle,
        currentDate: currentDate,
        targetCount: targetCount,
        initialCompleted: initialCompleted,
        unitLabel: unitLabel,
      ),
    );
  }

  @override
  State<QuantityDoneSheet> createState() => _QuantityDoneSheetState();
}

class _QuantityDoneSheetState extends State<QuantityDoneSheet> {
  late int _selectedCount;
  bool _pickingDateStep = false;

  @override
  void initState() {
    super.initState();
    _selectedCount =
        widget.initialCompleted > 0 ? widget.initialCompleted : widget.targetCount;
  }

  String get _unitText =>
      (widget.unitLabel != null && widget.unitLabel!.trim().isNotEmpty)
          ? ' ${widget.unitLabel!.trim()}'
          : '';

  int get _remaining => (widget.targetCount - _selectedCount).clamp(0, widget.targetCount);

  @override
  Widget build(BuildContext context) {
    final baseDate = DateTimeUtils.parseStorageDate(widget.currentDate);
    final tomorrow = baseDate.add(const Duration(days: 1));
    final tomorrowStr = DateTimeUtils.toStorageDate(tomorrow);
    final tomorrowLabel = DateTimeUtils.formatDisplayDate(tomorrowStr);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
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

          if (!_pickingDateStep) ...[
            Text(
              'How many did you complete?',
              style: AppTypography.heading2.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.taskTitle} (target: ${widget.targetCount}$_unitText)',
              style: AppTypography.bodyMuted.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 16),

            // Quick selection chips if target <= 12, else stepper
            if (widget.targetCount <= 12)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(widget.targetCount, (i) {
                  final val = i + 1;
                  final isSel = _selectedCount == val;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCount = val),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: isSel
                            ? AppColors.primaryBlue
                            : AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSel
                              ? AppColors.primaryBlue
                              : AppColors.borderSubtle,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '$val',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: isSel ? Colors.white : AppColors.textNavy,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: _selectedCount > 1
                        ? () => setState(() => _selectedCount--)
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      '$_selectedCount / ${widget.targetCount}$_unitText',
                      style: AppTypography.heading2.copyWith(fontSize: 20),
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: _selectedCount < widget.targetCount
                        ? () => setState(() => _selectedCount++)
                        : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (_remaining == 0) {
                    Navigator.of(context).pop(
                      QuantityDoneResult(completedCount: _selectedCount),
                    );
                  } else {
                    setState(() => _pickingDateStep = true);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.doneGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  _remaining == 0
                      ? 'Mark All Done (${widget.targetCount}$_unitText)'
                      : 'Done $_selectedCount — Schedule remaining $_remaining',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ] else ...[
            Text(
              'When will you do the remaining $_remaining$_unitText?',
              style: AppTypography.heading2.copyWith(fontSize: 17.5),
            ),
            const SizedBox(height: 4),
            Text(
              'Completed today: $_selectedCount$_unitText',
              style: AppTypography.bodyMuted.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 16),

            // Tomorrow (1-tap)
            _DateOptionTile(
              icon: Icons.fast_forward_rounded,
              iconBg: AppColors.pastelBlue,
              iconColor: AppColors.primaryBlue,
              title: 'Tomorrow',
              subtitle: 'Move remaining $_remaining$_unitText to $tomorrowLabel',
              onTap: () {
                Navigator.of(context).pop(
                  QuantityDoneResult(
                    completedCount: _selectedCount,
                    remainingTargetDate: tomorrowStr,
                  ),
                );
              },
            ),
            const SizedBox(height: 10),

            // Pick any date
            _DateOptionTile(
              icon: Icons.calendar_month_rounded,
              iconBg: const Color(0xFFFFF3E0),
              iconColor: const Color(0xFFE65100),
              title: 'Choose another date',
              subtitle: 'Pick a specific day on the calendar',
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
                    QuantityDoneResult(
                      completedCount: _selectedCount,
                      remainingTargetDate: DateTimeUtils.toStorageDate(picked),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => setState(() => _pickingDateStep = false),
                child: const Text('← Back'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DateOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DateOptionTile({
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
