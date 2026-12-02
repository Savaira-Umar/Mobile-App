import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_users.dart';
import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_buttons.dart';
import '../../domain/models/night_review_model.dart';
import '../../providers/app_providers.dart';

class NightReviewScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;

  const NightReviewScreen({
    super.key,
    required this.onBack,
  });

  @override
  ConsumerState<NightReviewScreen> createState() => _NightReviewScreenState();
}

class _NightReviewScreenState extends ConsumerState<NightReviewScreen> {
  final _noteController = TextEditingController();
  bool _loadedInitial = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveReview(
      String userId, String dateKey, int completed, int pending, NightReview? existing) async {
    final note = _noteController.text.trim();
    final now = DateTime.now();

    final review = NightReview(
      id: existing?.id ?? '${userId}_review_$dateKey',
      date: dateKey,
      completedTasks: completed,
      pendingTasks: pending,
      reflections: note,
      ownerUserId: userId,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      updatedBy: userId,
      version: (existing?.version ?? 0) + 1,
    );

    await ref.read(plannerActionsProvider).saveNightReview(review);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 1),
          content: Text('Night Review saved for today 🌙'),
          backgroundColor: AppColors.primaryBlue,
        ),
      );
    widget.onBack();
  }

  @override
  Widget build(BuildContext context) {
    final activeUserId =
        ref.watch(authProvider).activeUserId ?? AppUsers.savairaUid;
    final now = DateTime.now();
    final dateKey = DateTimeUtils.toStorageDate(now);
    final todayStr = DateFormat('EEEE, d MMMM yyyy').format(now);

    final tasksAsync = ref.watch(tasksProvider(activeUserId));
    final reviewAsync =
        ref.watch(nightReviewProvider((ownerUserId: activeUserId, date: dateKey)));

    final existingReview = reviewAsync.valueOrNull;
    if (!_loadedInitial && reviewAsync.hasValue) {
      _loadedInitial = true;
      _noteController.text = existingReview?.reflections ?? '';
    }

    final todayTasks = (tasksAsync.valueOrNull ?? [])
        .where((t) => t.date == dateKey)
        .toList();
    final completedCount = todayTasks.where((t) => t.isDone).length;
    final pendingCount = todayTasks.length - completedCount;

    return Scaffold(
      backgroundColor: AppColors.bgGradientStart,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: const Row(
          children: [
            Icon(Icons.nightlight_round, color: AppColors.primaryBlue, size: 20),
            SizedBox(width: 8),
            Text('Night Review'),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            // Crescent Moon Illustration Header
            Center(
              child: SvgPicture.asset(
                AssetPaths.moonCloud,
                width: 100,
                height: 78,
              ),
            ),
            const SizedBox(height: 12),

            Center(
              child: Text(
                'How was your day?',
                style: AppTypography.heading1.copyWith(fontSize: 22),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                todayStr,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ),

            const SizedBox(height: 22),

            // Two Summary Cards: Completed & Pending
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 8),
                    decoration: BoxDecoration(
                      color: AppColors.doneGreenLight,
                      borderRadius: AppTheme.cardBorderRadius,
                      border: Border.all(
                        color: AppColors.doneGreen.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.doneGreen,
                          size: 24,
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$completedCount Completed',
                            style: AppTypography.heading3.copyWith(
                              color: AppColors.doneGreenDark,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        Text(
                          'Great momentum!',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.doneGreenDark.withValues(alpha: 0.8),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 8),
                    decoration: BoxDecoration(
                      color: AppColors.dueRedLight,
                      borderRadius: AppTheme.cardBorderRadius,
                      border: Border.all(
                        color: AppColors.dueRed.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.pending_actions_rounded,
                          color: AppColors.dueRed,
                          size: 24,
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$pendingCount Pending',
                            style: AppTypography.heading3.copyWith(
                              color: AppColors.dueRedDark,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        Text(
                          'Can do tomorrow',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.dueRedDark.withValues(alpha: 0.8),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            // Note Section
            const Text(
              'What did you do today?',
              style: AppTypography.heading3,
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
                border: Border.all(
                  color: AppColors.borderSubtle.withValues(alpha: 0.8),
                ),
              ),
              child: TextField(
                controller: _noteController,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText:
                      'Write your thoughts, reflections and gratitude here...',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.all(16),
                ),
              ),
            ),

            const SizedBox(height: 28),

            // Save My Day Button
            AppPrimaryButton(
              label: 'Save My Day',
              icon: Icons.bookmark_added_rounded,
              onPressed: () => _saveReview(
                activeUserId,
                dateKey,
                completedCount,
                pendingCount,
                existingReview,
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
