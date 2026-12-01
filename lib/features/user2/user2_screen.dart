import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/constants/app_icons.dart';
import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/widgets/prayer_card.dart';
import '../../core/widgets/progress_bar.dart';
import '../../core/widgets/progress_ring.dart';
import '../../domain/models/namaz_model.dart';
import '../../providers/app_providers.dart';
import '../today/comments_bottom_sheet.dart';

class User2Screen extends ConsumerStatefulWidget {
  const User2Screen({super.key});

  @override
  ConsumerState<User2Screen> createState() => _User2ScreenState();
}

class _User2ScreenState extends ConsumerState<User2Screen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _errorMessage;
  int _failedAttempts = 0;
  bool _isLockedOut = false;

  // Tabs inside Unlocked User 2 space: 0 = Today, 1 = Goals, 2 = Namaz
  int _currentTab = 0;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _verifyCredentials() {
    if (_isLockedOut) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 1),
            content: Text('Too many attempts. Please wait 30 seconds.'),
            backgroundColor: AppColors.dueRed,
          ),
        );
      return;
    }

    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter both username and password.';
      });
      return;
    }

    final valid = ref
        .read(authProvider.notifier)
        .verifyPartnerCredentials(username, password);

    if (valid) {
      _usernameController.clear();
      _passwordController.clear();
      setState(() {
        _errorMessage = null;
        _failedAttempts = 0;
        _currentTab = 0;
      });
      ref.read(user2UnlockedProvider.notifier).state = true;
    } else {
      setState(() {
        _failedAttempts++;
        _errorMessage = 'Username or password is incorrect.';
        if (_failedAttempts >= 5) {
          _isLockedOut = true;
          Future.delayed(const Duration(seconds: 30), () {
            if (mounted) {
              setState(() {
                _isLockedOut = false;
                _failedAttempts = 0;
              });
            }
          });
        }
      });
    }
  }

  void _lockSpace() {
    _usernameController.clear();
    _passwordController.clear();
    ref.read(user2UnlockedProvider.notifier).state = false;
  }

  @override
  Widget build(BuildContext context) {
    final isUnlocked = ref.watch(user2UnlockedProvider);
    return isUnlocked ? _buildUnlockedSpace() : _buildLockedGate();
  }

  // S9 Locked Gate Screen (Always asks for Username + Password)
  Widget _buildLockedGate() {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Shield with padlock illustration
              SvgPicture.asset(
                AssetPaths.shieldLock,
                width: 82,
                height: 90,
              ),

              const SizedBox(height: 18),

              const Text('User 2', style: AppTypography.heading1),
              const SizedBox(height: 6),
              Text(
                'Enter username and password to access User 2\'s space',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMuted,
              ),

              const SizedBox(height: 22),

              // Username Input
              TextField(
                controller: _usernameController,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: const InputDecoration(
                  hintText: 'Enter Username',
                  prefixIcon: Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primaryBlue,
                    size: 20,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Password Input
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _verifyCredentials(),
                decoration: InputDecoration(
                  hintText: 'Enter Password',
                  prefixIcon: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.primaryBlue,
                    size: 20,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.textLight,
                      size: 20,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.dueRed,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Full-width blue Continue button with arrow
              AppPrimaryButton(
                label: 'Continue',
                icon: Icons.arrow_forward_rounded,
                onPressed: _verifyCredentials,
              ),

              const SizedBox(height: 28),

              SvgPicture.asset(
                AssetPaths.privacyPeople,
                width: 105,
                height: 60,
              ),
              const SizedBox(height: 8),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 13,
                    color: AppColors.textLight,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Your privacy is our priority',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textLight,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // S9 Unlocked View-Only Space
  Widget _buildUnlockedSpace() {
    final auth = ref.watch(authProvider);
    final partnerId = auth.partnerUserId;
    final partnerProfileAsync = ref.watch(profileProvider(partnerId));
    final partnerName =
        partnerProfileAsync.valueOrNull?.displayName ?? auth.partnerDisplayName;
    final activeUserName = auth.displayName;

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        children: [
          // Header: Hello, <Real Name> 💕 with lock button (Overflow-safe)
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'View-Only Space',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.user2Pink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hello, $partnerName 💕',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.heading1.copyWith(fontSize: 22),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.lock_rounded, color: AppColors.primaryBlue),
                tooltip: 'Lock User 2 Space',
                onPressed: _lockSpace,
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Segmented Control: Today / Goals / Namaz
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.borderSubtle.withValues(alpha: 0.8),
              ),
            ),
            child: Row(
              children: [
                _buildSegmentTab('Today', 0),
                _buildSegmentTab('Goals', 1),
                _buildSegmentTab('Namaz', 2),
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (_currentTab == 0)
            _buildUser2Today(partnerId, partnerName, activeUserName),
          if (_currentTab == 1) _buildUser2Goals(partnerId),
          if (_currentTab == 2) _buildUser2Namaz(partnerId),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSegmentTab(String title, int index) {
    final isSelected = _currentTab == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _currentTab = index;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTypography.fontUi,
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.textNavy,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUser2Today(
      String partnerId, String partnerName, String activeUserName) {
    final todayKey = DateTimeUtils.todayStorageDate();
    final tasksAsync = ref.watch(tasksProvider(partnerId));

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => EmptyStateWidget(
        title: 'Could not load tasks',
        message: err.toString(),
      ),
      data: (allTasks) {
        final tasks = allTasks.where((t) => t.date == todayKey).toList();
        final done = tasks.where((t) => t.isDone).length;
        final total = tasks.length;
        final progress = total > 0 ? (done / total) : 0.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Progress Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Row(
                children: [
                  ProgressRing(
                    completed: done,
                    total: total,
                    size: 66,
                    strokeWidth: 6,
                    progressColor: AppColors.user2Pink,
                    trackColor: AppColors.user2PinkLight,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$partnerName\'s Progress',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.heading3,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$done of $total tasks finished today',
                          style: AppTypography.caption,
                        ),
                        const SizedBox(height: 8),
                        AppProgressBar(
                          progress: progress,
                          height: 6,
                          trackColor: AppColors.user2PinkLight,
                          fillColor: AppColors.user2Pink,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            const Text('Today\'s Tasks (View Only)', style: AppTypography.heading3),
            const SizedBox(height: 10),

            if (tasks.isEmpty)
              const EmptyStateWidget(
                title: 'No tasks for today',
                message: 'No scheduled tasks found for today yet.',
              )
            else
              ...tasks.map((task) {
                final iconItem = AppIcons.getByKey(task.iconKey);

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
                      IconTile(
                        icon: iconItem.icon,
                        backgroundColor: task.isDone
                            ? AppColors.doneGreenLight
                            : iconItem.bg,
                        iconColor: task.isDone
                            ? AppColors.doneGreenDark
                            : iconItem.fg,
                        size: 40,
                        iconSize: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.heading3.copyWith(
                                fontSize: 14,
                                decoration: task.isDone
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              task.time,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.primaryBlue,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Speech bubble for comments (viewers CAN leave comments!)
                      GestureDetector(
                        onTap: () {
                          CommentsBottomSheet.show(
                            context,
                            task,
                            currentUserName: activeUserName,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 14,
                                color: AppColors.primaryBlue,
                              ),
                              if (task.commentCount > 0) ...[
                                const SizedBox(width: 4),
                                Text(
                                  '${task.commentCount}',
                                  style: AppTypography.caption.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryBlue,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(width: 6),

                      // Status Indicator (View-only)
                      Container(
                        width: 24,
                        height: 24,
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
                            ? const Icon(Icons.check_rounded,
                                size: 14, color: Colors.white)
                            : null,
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Widget _buildUser2Goals(String partnerId) {
    final goalsAsync = ref.watch(goalsProvider(partnerId));

    return goalsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => EmptyStateWidget(
        title: 'Could not load goals',
        message: err.toString(),
      ),
      data: (goals) {
        if (goals.isEmpty) {
          return const EmptyStateWidget(
            title: 'No goals yet',
            message: 'No active goals found.',
          );
        }

        return Column(
          children: goals.map((goal) {
            final iconItem = AppIcons.getByKey(goal.iconKey);
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconTile(
                        icon: iconItem.icon,
                        backgroundColor: iconItem.bg,
                        iconColor: iconItem.fg,
                        size: 42,
                        iconSize: 20,
                        isCircle: true,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              goal.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.heading3,
                            ),
                            Text(
                              'Target: ${DateTimeUtils.formatDisplayDate(goal.targetDate)}',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${goal.completedTasks}/${goal.totalTasks} tasks',
                        style: AppTypography.caption.copyWith(fontSize: 11),
                      ),
                      Text(
                        '${(goal.progressPercentage * 100).toInt()}%',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.user2Pink,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  AppProgressBar(
                    progress: goal.progressPercentage,
                    fillColor: AppColors.user2Pink,
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  PrayerStatus _toPrayerStatus(PrayerEntry e) {
    if (e.isDone) return PrayerStatus.completed;
    if (e.isMissed) return PrayerStatus.missed;
    return PrayerStatus.none;
  }

  Widget _buildUser2Namaz(String partnerId) {
    final todayKey = DateTimeUtils.todayStorageDate();
    final namazAsync =
        ref.watch(namazProvider((ownerUserId: partnerId, date: todayKey)));

    return namazAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => EmptyStateWidget(
        title: 'Could not load Namaz record',
        message: err.toString(),
      ),
      data: (record) => Column(
        children: [
          PrayerCard(
            name: 'Fajr',
            time: record.fajr.time,
            skyIcon: Icons.wb_twilight_rounded,
            iconBg: AppColors.pastelBlue,
            iconFg: AppColors.iconBlue,
            status: _toPrayerStatus(record.fajr),
            showEditIcon: false,
          ),
          PrayerCard(
            name: 'Zuhar',
            time: record.zuhar.time,
            skyIcon: Icons.wb_sunny_rounded,
            iconBg: AppColors.pastelYellow,
            iconFg: AppColors.iconYellow,
            status: _toPrayerStatus(record.zuhar),
            showEditIcon: false,
          ),
          PrayerCard(
            name: 'Asar',
            time: record.asar.time,
            skyIcon: Icons.sunny_snowing,
            iconBg: AppColors.pastelOrange,
            iconFg: AppColors.iconOrange,
            status: _toPrayerStatus(record.asar),
            showEditIcon: false,
          ),
          PrayerCard(
            name: 'Maghrib',
            time: record.maghrib.time,
            skyIcon: Icons.nightlight_round,
            iconBg: AppColors.pastelCoral,
            iconFg: AppColors.iconCoral,
            status: _toPrayerStatus(record.maghrib),
            showEditIcon: false,
          ),
          PrayerCard(
            name: 'Isha',
            time: record.isha.time,
            skyIcon: Icons.bedtime_rounded,
            iconBg: AppColors.pastelPurple,
            iconFg: AppColors.iconPurple,
            status: _toPrayerStatus(record.isha),
            showEditIcon: false,
          ),
        ],
      ),
    );
  }
}
