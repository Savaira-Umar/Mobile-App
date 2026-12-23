import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants/app_users.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_typography.dart';
import 'core/widgets/app_shell.dart';
import 'features/auth/login_screen.dart';
import 'features/email/email_dashboard_screen.dart';
import 'features/email/email_detail_screen.dart';
import 'features/email/email_settings_screen.dart';
import 'features/goals/add_edit_goal_screen.dart';
import 'features/goals/goal_details_screen.dart';
import 'features/goals/goals_list_screen.dart';
import 'features/namaz/namaz_screen.dart';
import 'features/night_review/night_review_screen.dart';
import 'features/plan/daily_plan_screen.dart';
import 'features/plan/weekly_plan_screen.dart';
import 'features/settings/notification_settings_screen.dart';
import 'features/settings/profile_settings_screen.dart';
import 'features/today/add_edit_task_screen.dart';
import 'features/today/comments_bottom_sheet.dart';
import 'features/today/task_details_screen.dart';
import 'features/today/today_screen.dart';
import 'features/user2/user2_screen.dart';
import 'providers/app_providers.dart';
import 'providers/direct_message_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp().timeout(const Duration(seconds: 5));
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } catch (e) {
    debugPrint('Firebase initialization warning: $e');
  }
  runApp(const ProviderScope(child: OurdayApp()));
}

class OurdayApp extends ConsumerWidget {
  const OurdayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    final String stateKey;
    final Widget rootHome;

    if (!auth.isInitialized) {
      stateKey = 'loading';
      rootHome = const Scaffold(
        backgroundColor: AppColors.bgGradientStart,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Ourday', style: AppTypography.logoScript),
              SizedBox(height: 16),
              CircularProgressIndicator(),
            ],
          ),
        ),
      );
    } else if (!auth.isLoggedIn) {
      stateKey = 'logged_out';
      rootHome = const LoginScreen();
    } else {
      stateKey = 'user_${auth.activeUserId}';
      rootHome = MainNavigationShellHost(activeUid: auth.activeUserId!);
    }

    // Distinct ValueKey per auth state ensures old Navigator, Overlay & routes dispose cleanly on logout/login.
    return MaterialApp(
      key: ValueKey(stateKey),
      title: 'Ourday',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: rootHome,
    );
  }
}

class MainNavigationShellHost extends ConsumerStatefulWidget {
  final String activeUid;

  const MainNavigationShellHost({
    super.key,
    required this.activeUid,
  });

  @override
  ConsumerState<MainNavigationShellHost> createState() =>
      _MainNavigationShellHostState();
}

class _MainNavigationShellHostState
    extends ConsumerState<MainNavigationShellHost> {
  int _selectedTabIndex = 0;
  StreamSubscription<String>? _notifTapSub;
  final Set<String> _knownMessageIds = {};
  final Set<String> _knownAssignedTaskIds = {};
  bool _messagesSeeded = false;
  bool _assignedSeeded = false;

  @override
  void initState() {
    super.initState();
    _notifTapSub =
        NotificationService.instance.onNotificationTap.listen((payload) {
      if (mounted) {
        _handleNotificationPayload(payload);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.microtask(() async {
        await NotificationService.instance.init();
        await NotificationService.instance.requestPermissions();
        if (!mounted) return;
        await ref
            .read(plannerActionsProvider)
            .syncUserNotifications(widget.activeUid);
        final pendingPayload =
            NotificationService.instance.consumePendingPayload();
        if (pendingPayload != null && mounted) {
          _handleNotificationPayload(pendingPayload);
        }
      });
    });
  }

  @override
  void dispose() {
    _notifTapSub?.cancel();
    super.dispose();
  }

  void _handleNotificationPayload(String payload) {
    final auth = ref.read(authProvider);
    if (!auth.isLoggedIn) return;

    if (payload == NotificationService.nightReviewPayload) {
      _navigateTo(
        NightReviewScreen(
          onBack: () => Navigator.of(context).pop(),
        ),
      );
    } else if (payload == 'today') {
      setState(() {
        _selectedTabIndex = 0;
      });
    }
  }

  void _navigateTo(Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => screen),
    );
  }

  String _activeUserName() {
    return ref.read(profileProvider(widget.activeUid)).valueOrNull?.displayName ??
        AppUsers.defaultDisplayName(widget.activeUid);
  }

  void _openTaskDetails(dynamic task) {
    final activeUserName = _activeUserName();
    _navigateTo(
      TaskDetailsScreen(
        task: task,
        onBack: () => Navigator.of(context).pop(),
        onEdit: (t) {
          Navigator.of(context).pop();
          _navigateTo(
            AddEditTaskScreen(
              initialTask: t,
              onBack: () => Navigator.of(context).pop(),
            ),
          );
        },
        onOpenComments: (t) {
          CommentsBottomSheet.show(
            context,
            t,
            currentUserName: activeUserName,
          );
        },
      ),
    );
  }

  void _onSidebarTabSelected(int index) {
    // Auto-lock User 2 whenever leaving tab 3 ("User 2")
    if (_selectedTabIndex == 3 && index != 3) {
      ref.read(user2UnlockedProvider.notifier).state = false;
    }
    setState(() {
      _selectedTabIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Notify on new incoming direct message from partner
    ref.listen(directMessagesProvider, (_, next) {
      final list = next.valueOrNull;
      if (list == null) return;
      if (!_messagesSeeded) {
        _knownMessageIds.addAll(list.map((m) => m.id));
        _messagesSeeded = true;
        return;
      }
      for (final msg in list) {
        if (_knownMessageIds.add(msg.id) &&
            msg.senderUserId != widget.activeUid) {
          NotificationService.instance.showInstantNotification(
            id: msg.id.hashCode & 0x7fffffff,
            title: 'Message from ${msg.senderName}',
            body: msg.text,
            payload: 'today',
          );
        }
      }
    });

    // Notify on newly assigned task from partner
    ref.listen(tasksProvider(widget.activeUid), (_, next) {
      final list = next.valueOrNull;
      if (list == null) return;
      final assigned = list.where(
        (t) =>
            t.isAssigned &&
            t.assignedByUserId != widget.activeUid &&
            !t.deleted,
      );
      if (!_assignedSeeded) {
        _knownAssignedTaskIds.addAll(assigned.map((t) => t.id));
        _assignedSeeded = true;
        return;
      }
      for (final task in assigned) {
        if (_knownAssignedTaskIds.add(task.id)) {
          final sender = task.assignedByName ?? 'Partner';
          NotificationService.instance.showInstantNotification(
            id: task.id.hashCode & 0x7fffffff,
            title: 'New Task Assigned by $sender',
            body: task.title,
            payload: 'today',
          );
        }
      }
    });

    final activeDisplayName =
        ref.watch(profileProvider(widget.activeUid)).valueOrNull?.displayName ??
            AppUsers.defaultDisplayName(widget.activeUid);

    final isUser2Locked = !ref.watch(user2UnlockedProvider);

    final screens = [
      // 0: Today Screen (S1)
      TodayScreen(
        onOpenNotifications: () {
          _navigateTo(
            NotificationSettingsScreen(
              onBack: () => Navigator.of(context).pop(),
            ),
          );
        },
        onOpenProfile: () {
          _navigateTo(
            ProfileSettingsScreen(
              onBack: () => Navigator.of(context).pop(),
              onOpenNotificationSettings: () {
                _navigateTo(
                  NotificationSettingsScreen(
                    onBack: () => Navigator.of(context).pop(),
                  ),
                );
              },
              onLogout: () async {
                await ref.read(authProvider.notifier).logout();
              },
            ),
          );
        },
        onViewAllTasks: () {
          _navigateTo(
            DailyPlanScreen(
              onBack: () => Navigator.of(context).pop(),
              onOpenTaskDetails: _openTaskDetails,
              onAddTask: (date) {
                _navigateTo(
                  AddEditTaskScreen(
                    initialDate: date,
                    onBack: () => Navigator.of(context).pop(),
                  ),
                );
              },
              onOpenComments: (t) {
                CommentsBottomSheet.show(
                  context,
                  t,
                  currentUserName: activeDisplayName,
                );
              },
            ),
          );
        },
        onOpenWeeklyPlan: () {
          _navigateTo(
            WeeklyPlanScreen(
              onBack: () => Navigator.of(context).pop(),
              onOpenTaskDetails: _openTaskDetails,
              onAddTask: (date) {
                _navigateTo(
                  AddEditTaskScreen(
                    initialDate: date,
                    onBack: () => Navigator.of(context).pop(),
                  ),
                );
              },
              onOpenComments: (t) {
                CommentsBottomSheet.show(
                  context,
                  t,
                  currentUserName: activeDisplayName,
                );
              },
            ),
          );
        },
        onOpenTaskDetails: _openTaskDetails,
        onAddTask: () {
          _navigateTo(
            AddEditTaskScreen(
              onBack: () => Navigator.of(context).pop(),
            ),
          );
        },
        onOpenNightReview: () {
          _navigateTo(
            NightReviewScreen(
              onBack: () => Navigator.of(context).pop(),
            ),
          );
        },
        onOpenComments: (task) {
          CommentsBottomSheet.show(
            context,
            task,
            currentUserName: activeDisplayName,
          );
        },
      ),

      // 1: Goals Screen (S4)
      GoalsListScreen(
        onOpenGoal: (goal) {
          _navigateTo(
            GoalDetailsScreen(
              goal: goal,
              onBack: () => Navigator.of(context).pop(),
              onEditGoal: (g) {
                Navigator.of(context).pop();
                _navigateTo(
                  AddEditGoalScreen(
                    initialGoal: g,
                    onBack: () => Navigator.of(context).pop(),
                  ),
                );
              },
              onAddTaskForGoal: () {
                _navigateTo(
                  AddEditTaskScreen(
                    initialGoalId: goal.id,
                    onBack: () => Navigator.of(context).pop(),
                  ),
                );
              },
              onOpenTaskDetails: _openTaskDetails,
            ),
          );
        },
        onAddGoal: () {
          _navigateTo(
            AddEditGoalScreen(
              onBack: () => Navigator.of(context).pop(),
            ),
          );
        },
      ),

      // 2: Namaz Screen (S8)
      const NamazScreen(),

      // 3: User 2 Screen (S9)
      const User2Screen(),

      // 4: AI Email Assistant Dashboard
      EmailDashboardScreen(
        onOpenEmail: (email) {
          _navigateTo(
            EmailDetailScreen(
              email: email,
              onBack: () => Navigator.of(context).pop(),
            ),
          );
        },
        onOpenSettings: () {
          _navigateTo(
            EmailSettingsScreen(
              onBack: () => Navigator.of(context).pop(),
            ),
          );
        },
      ),
    ];

    return AppShell(
      selectedIndex: _selectedTabIndex,
      isUser2Locked: isUser2Locked,
      onItemSelected: _onSidebarTabSelected,
      child: screens[_selectedTabIndex],
    );
  }
}
