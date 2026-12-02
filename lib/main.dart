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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } catch (e) {
    debugPrint('Firebase initialization warning: $e');
  }
  await NotificationService.instance.init();
  runApp(const ProviderScope(child: OurdayApp()));
}

class OurdayApp extends StatelessWidget {
  const OurdayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ourday',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainNavigationShellHost(),
    );
  }
}

class MainNavigationShellHost extends ConsumerStatefulWidget {
  const MainNavigationShellHost({super.key});

  @override
  ConsumerState<MainNavigationShellHost> createState() =>
      _MainNavigationShellHostState();
}

class _MainNavigationShellHostState
    extends ConsumerState<MainNavigationShellHost> {
  int _selectedTabIndex = 0;
  String? _lastSyncedUserId;
  StreamSubscription<String>? _notifTapSub;

  @override
  void initState() {
    super.initState();
    _notifTapSub = NotificationService.instance.onNotificationTap.listen((payload) {
      if (mounted) {
        _handleNotificationPayload(payload);
      }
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

  String _activeUserName(String activeUid) {
    return ref.read(profileProvider(activeUid)).valueOrNull?.displayName ??
        AppUsers.defaultDisplayName(activeUid);
  }

  void _openTaskDetails(dynamic task) {
    final activeUid =
        ref.read(authProvider).activeUserId ?? AppUsers.savairaUid;
    final activeUserName = _activeUserName(activeUid);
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
    final auth = ref.watch(authProvider);

    if (!auth.isInitialized) {
      return Scaffold(
        backgroundColor: AppColors.bgGradientStart,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text('Ourday', style: AppTypography.logoScript),
              SizedBox(height: 16),
              CircularProgressIndicator(),
            ],
          ),
        ),
      );
    }

    if (!auth.isLoggedIn) {
      _lastSyncedUserId = null;
      return const LoginScreen();
    }

    final activeUid = auth.activeUserId!;
    final activeDisplayName =
        ref.watch(profileProvider(activeUid)).valueOrNull?.displayName ??
            AppUsers.defaultDisplayName(activeUid);

    if (_lastSyncedUserId != activeUid) {
      _lastSyncedUserId = activeUid;
      Future.microtask(() async {
        await NotificationService.instance.requestPermissions();
        await ref.read(plannerActionsProvider).syncUserNotifications(activeUid);
        final pendingPayload = NotificationService.instance.consumePendingPayload();
        if (pendingPayload != null && mounted) {
          _handleNotificationPayload(pendingPayload);
        }
      });
    }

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
                Navigator.of(context).popUntil((route) => route.isFirst);
                await ref.read(authProvider.notifier).logout();
                if (mounted) {
                  setState(() {
                    _selectedTabIndex = 0;
                  });
                }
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
    ];

    return AppShell(
      selectedIndex: _selectedTabIndex,
      isUser2Locked: isUser2Locked,
      onItemSelected: _onSidebarTabSelected,
      child: screens[_selectedTabIndex],
    );
  }
}
