import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/constants/app_icons.dart';
import '../../core/constants/app_users.dart';
import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/widgets/prayer_card.dart';
import '../../core/widgets/profile_image_viewer.dart';
import '../../core/widgets/progress_bar.dart';
import '../../core/widgets/progress_ring.dart';
import '../../domain/models/namaz_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/direct_message_provider.dart';
import '../today/comments_bottom_sheet.dart';

class User2Screen extends ConsumerStatefulWidget {
  const User2Screen({super.key});

  @override
  ConsumerState<User2Screen> createState() => _User2ScreenState();
}

class _User2ScreenState extends ConsumerState<User2Screen> {
  final _nameController = TextEditingController();
  final _pinController = TextEditingController();
  bool _obscurePin = true;
  bool _isBusy = false;
  String? _errorMessage;
  int _failedAttempts = 0;
  bool _isLockedOut = false;

  // Tabs inside Unlocked User 2 space: 0 = Today, 1 = Goals, 2 = Namaz, 3 = Chat
  int _currentTab = 0;
  final _messageController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _pinController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _setupGate(String ownerUid) async {
    final name = _nameController.text.trim();
    final pin = _pinController.text.trim();

    if (name.isEmpty || pin.length < 4) {
      setState(() {
        _errorMessage = 'Enter a name and a PIN/passcode of at least 4 characters.';
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    await ref.read(plannerActionsProvider).setupUser2Gate(ownerUid, name, pin);

    if (!mounted) return;
    _nameController.clear();
    _pinController.clear();
    setState(() {
      _isBusy = false;
      _currentTab = 0;
    });
    ref.read(user2UnlockedProvider.notifier).state = true;
  }

  Future<void> _verifyCredentials(String ownerUid) async {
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

    final name = _nameController.text.trim();
    final pin = _pinController.text.trim();

    if (name.isEmpty || pin.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter both name and PIN.';
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    final valid =
        await ref.read(plannerActionsProvider).verifyUser2Gate(ownerUid, name, pin);

    if (!mounted) return;
    setState(() {
      _isBusy = false;
    });

    if (valid) {
      _nameController.clear();
      _pinController.clear();
      setState(() {
        _errorMessage = null;
        _failedAttempts = 0;
        _currentTab = 0;
      });
      ref.read(user2UnlockedProvider.notifier).state = true;
    } else {
      setState(() {
        _failedAttempts++;
        _errorMessage = 'Name or PIN is incorrect.';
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
    _nameController.clear();
    _pinController.clear();
    ref.read(user2UnlockedProvider.notifier).state = false;
  }

  @override
  Widget build(BuildContext context) {
    final isUnlocked = ref.watch(user2UnlockedProvider);
    final activeUid = ref.watch(authProvider).activeUserId ?? AppUsers.savairaUid;
    final myProfileAsync = ref.watch(profileProvider(activeUid));
    final isConfigured = myProfileAsync.valueOrNull?.isUser2Configured ?? false;

    if (isUnlocked) {
      return _buildUnlockedSpace();
    }
    return _buildLockedGate(activeUid, isConfigured, myProfileAsync.isLoading);
  }

  // S9 Locked Gate Screen (First-time setup OR Salted SHA-256 verification)
  Widget _buildLockedGate(
      String ownerUid, bool isConfigured, bool isLoadingProfile) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgPicture.asset(
                AssetPaths.shieldLock,
                width: 82,
                height: 90,
              ),
              const SizedBox(height: 18),
              Text(
                isConfigured ? 'User 2' : 'Set Up User 2 Lock',
                style: AppTypography.heading1,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                isConfigured
                    ? 'Enter name and PIN to access User 2\'s space'
                    : 'Choose a secret name and PIN to protect User 2\'s page',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMuted,
              ),
              const SizedBox(height: 22),

              TextField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: isConfigured ? 'Enter Name' : 'Set User 2 Name',
                  prefixIcon: const Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primaryBlue,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _pinController,
                obscureText: _obscurePin,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => isConfigured
                    ? _verifyCredentials(ownerUid)
                    : _setupGate(ownerUid),
                decoration: InputDecoration(
                  hintText: isConfigured ? 'Enter PIN' : 'Set PIN (min 4 chars)',
                  prefixIcon: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.primaryBlue,
                    size: 20,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePin
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.textLight,
                      size: 20,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePin = !_obscurePin;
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

              AppPrimaryButton(
                label: isConfigured ? 'Continue' : 'Save Lock & Continue',
                icon: Icons.arrow_forward_rounded,
                isLoading: _isBusy || isLoadingProfile,
                onPressed: isLoadingProfile
                    ? null
                    : () => isConfigured
                        ? _verifyCredentials(ownerUid)
                        : _setupGate(ownerUid),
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
                      'Protected by salted SHA-256 hash',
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

  // S9 Unlocked Live View-Only Space
  Widget _buildUnlockedSpace() {
    final auth = ref.watch(authProvider);
    final activeUid = auth.activeUserId ?? AppUsers.savairaUid;
    final partnerUid = auth.partnerUid;

    final myProfile = ref.watch(profileProvider(activeUid)).valueOrNull;
    final partnerProfile = ref.watch(profileProvider(partnerUid)).valueOrNull;

    final partnerName =
        partnerProfile?.displayName ?? AppUsers.defaultDisplayName(partnerUid);
    final activeUserName =
        myProfile?.displayName ?? AppUsers.defaultDisplayName(activeUid);
    final partnerAvatarB64 = partnerProfile?.avatarBase64;

    ImageProvider? partnerAvatarImg;
    if (partnerAvatarB64 != null && partnerAvatarB64.isNotEmpty) {
      try {
        partnerAvatarImg = MemoryImage(base64Decode(partnerAvatarB64));
      } catch (_) {}
    }

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        children: [
          // Header with Zoomable Partner Avatar + Hello <Real Name> + Assign + Lock
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  if (partnerAvatarImg != null) {
                    ProfileImageViewer.show(
                      context,
                      imageProvider: partnerAvatarImg,
                      title: partnerName,
                      heroTag: 'partner_avatar_$partnerUid',
                    );
                  }
                },
                child: Hero(
                  tag: 'partner_avatar_$partnerUid',
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.user2PinkLight,
                    backgroundImage: partnerAvatarImg,
                    child: partnerAvatarImg == null
                        ? Text(
                            partnerName.isNotEmpty
                                ? partnerName[0].toUpperCase()
                                : 'U',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.user2Pink,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Partner Space',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.user2Pink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Hello, $partnerName 💕',
                        maxLines: 1,
                        style: AppTypography.heading1.copyWith(fontSize: 19),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.add_task_rounded,
                  color: AppColors.primaryBlue,
                ),
                tooltip: 'Assign Task to $partnerName',
                onPressed: () => _showAssignTaskDialog(
                  fromUserId: activeUid,
                  fromUserName: activeUserName,
                  toUserId: partnerUid,
                  partnerName: partnerName,
                ),
              ),
              IconButton(
                icon:
                    const Icon(Icons.lock_rounded, color: AppColors.primaryBlue),
                tooltip: 'Lock User 2 Space',
                onPressed: _lockSpace,
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Segmented Control: Today / Goals / Namaz / Chat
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
                _buildSegmentTab('Chat', 3),
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (_currentTab == 0)
            _buildUser2Today(partnerUid, partnerName, activeUserName),
          if (_currentTab == 1) _buildUser2Goals(partnerUid, partnerName),
          if (_currentTab == 2) _buildUser2Namaz(partnerUid, partnerName),
          if (_currentTab == 3)
            _buildDirectChat(activeUid, activeUserName, partnerUid, partnerName),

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
      String partnerUid, String partnerName, String activeUserName) {
    final todayKey = DateTimeUtils.todayStorageDate();
    final tasksAsync = ref.watch(tasksProvider(partnerUid));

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
                final commentCount =
                    ref.watch(commentsProvider(task.id)).valueOrNull?.length ??
                        task.commentCount;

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
                            Wrap(
                              spacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  task.time,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.primaryBlue,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: AppColors.user2PinkLight,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    partnerName,
                                    style: AppTypography.caption.copyWith(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.user2Pink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Speech bubble for comments (viewer CAN add/edit/delete own comments)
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
                              if (commentCount > 0) ...[
                                const SizedBox(width: 4),
                                Text(
                                  '$commentCount',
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

  Widget _buildUser2Goals(String partnerUid, String partnerName) {
    final goalsAsync = ref.watch(goalsProvider(partnerUid));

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
                              '$partnerName • Target: ${DateTimeUtils.formatDisplayDate(goal.targetDate)}',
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

  Widget _buildUser2Namaz(String partnerUid, String partnerName) {
    final todayKey = DateTimeUtils.todayStorageDate();
    final namazAsync =
        ref.watch(namazProvider((ownerUserId: partnerUid, date: todayKey)));

    return namazAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => EmptyStateWidget(
        title: 'Could not load Namaz record',
        message: err.toString(),
      ),
      data: (record) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              '$partnerName\'s Namaz Today (${record.completedCount}/5)',
              style: AppTypography.caption.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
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

  Future<void> _showAssignTaskDialog({
    required String fromUserId,
    required String fromUserName,
    required String toUserId,
    required String partnerName,
  }) async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();
    int? durationMinutes;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Assign Task to $partnerName'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Task Title',
                    hintText: 'e.g. Complete report',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'Any details...',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Date: ${DateTimeUtils.formatDisplayDate(DateTimeUtils.toStorageDate(selectedDate))}',
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textNavy,
                  ),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setDialogState(() => selectedDate = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: const Text('Change Date'),
                ),
                const SizedBox(height: 6),
                Text(
                  '$partnerName will pick their own time.',
                  style: AppTypography.bodyMuted.copyWith(fontSize: 11.5),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in const <String, int>{
                      '20m': 20,
                      '30m': 30,
                      '1h': 60,
                      '2h': 120,
                    }.entries)
                      ChoiceChip(
                        label: Text(entry.key),
                        selected: durationMinutes == entry.value,
                        onSelected: (sel) => setDialogState(
                          () => durationMinutes = sel ? entry.value : null,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) return;
                try {
                  await ref.read(plannerActionsProvider).assignTaskToPartner(
                        fromUserId: fromUserId,
                        fromUserName: fromUserName,
                        toUserId: toUserId,
                        title: title,
                        description: descCtrl.text.trim(),
                        date: DateTimeUtils.toStorageDate(selectedDate),
                        durationMinutes: durationMinutes,
                      );
                  if (!ctx.mounted) return;
                  Navigator.of(ctx).pop();
                } catch (e) {
                  if (!ctx.mounted) return;
                  ScaffoldMessenger.of(ctx)
                    ..clearSnackBars()
                    ..showSnackBar(
                      SnackBar(
                        content: Text('Failed to assign task: $e'),
                        backgroundColor: AppColors.dueRedDark,
                      ),
                    );
                }
              },
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();
    descCtrl.dispose();
  }

  Widget _buildDirectChat(
    String activeUid,
    String activeUserName,
    String partnerUid,
    String partnerName,
  ) {
    final messagesAsync = ref.watch(directMessagesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 240, maxHeight: 380),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.cardWhite,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.borderSubtle.withValues(alpha: 0.7),
            ),
          ),
          child: messagesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => EmptyStateWidget(
              title: 'Chat unavailable',
              message: err.toString(),
            ),
            data: (messages) {
              if (messages.isEmpty) {
                return Center(
                  child: Text(
                    'No messages yet. Say hi to $partnerName!',
                    style: AppTypography.bodyMuted,
                    textAlign: TextAlign.center,
                  ),
                );
              }
              return ListView.builder(
                shrinkWrap: true,
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final msg = messages[index];
                  final isMe = msg.senderUserId == activeUid;
                  return Align(
                    alignment:
                        isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      constraints: const BoxConstraints(maxWidth: 260),
                      decoration: BoxDecoration(
                        color: isMe
                            ? AppColors.primaryBlue
                            : AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!isMe)
                            Text(
                              msg.senderName,
                              style: AppTypography.caption.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.user2Pink,
                              ),
                            ),
                          Text(
                            msg.text,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: isMe ? Colors.white : AppColors.textNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                textInputAction: TextInputAction.send,
                decoration: InputDecoration(
                  hintText: 'Message $partnerName...',
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
                onSubmitted: (_) => _sendDirectMessage(
                  activeUid,
                  activeUserName,
                  partnerUid,
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: AppColors.primaryBlue,
              child: IconButton(
                icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                onPressed: () => _sendDirectMessage(
                  activeUid,
                  activeUserName,
                  partnerUid,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _sendDirectMessage(
    String activeUid,
    String activeUserName,
    String partnerUid,
  ) async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    await ref.read(directMessageActionsProvider).sendMessage(
          senderUserId: activeUid,
          senderName: activeUserName,
          receiverUserId: partnerUid,
          text: text,
        );
  }
}
