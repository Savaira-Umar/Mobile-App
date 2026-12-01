import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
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

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SavairaApp()));
}

class SavairaApp extends StatelessWidget {
  const SavairaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Savaira',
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

  void _navigateTo(Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => screen),
    );
  }

  void _openTaskDetails(dynamic task) {
    final activeUserName = ref.read(authProvider).displayName;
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
      return const Scaffold(
        backgroundColor: AppColors.bgGradientStart,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!auth.isLoggedIn) {
      return const LoginScreen();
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
                  currentUserName: auth.displayName,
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
                  currentUserName: auth.displayName,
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
            currentUserName: auth.displayName,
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
