import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../core/utils/date_time_utils.dart';
import '../data/local/auth_service.dart';
import '../data/local/local_comment_repository.dart';
import '../data/local/local_goal_repository.dart';
import '../data/local/local_json_storage.dart';
import '../data/local/local_namaz_repository.dart';
import '../data/local/local_night_review_repository.dart';
import '../data/local/local_profile_repository.dart';
import '../data/local/local_settings_repository.dart';
import '../data/local/local_task_repository.dart';
import '../domain/models/comment_model.dart';
import '../domain/models/goal_model.dart';
import '../domain/models/namaz_model.dart';
import '../domain/models/night_review_model.dart';
import '../domain/models/task_model.dart';
import '../domain/models/user_profile_model.dart';
import '../domain/models/user_settings_model.dart';
import '../domain/repositories/comment_repository.dart';
import '../domain/repositories/goal_repository.dart';
import '../domain/repositories/namaz_repository.dart';
import '../domain/repositories/night_review_repository.dart';
import '../domain/repositories/profile_repository.dart';
import '../domain/repositories/settings_repository.dart';
import '../domain/repositories/task_repository.dart';

// ---------------------------------------------------------------------------
// Repository Providers (swappable for Firestore in Phase 4)
// ---------------------------------------------------------------------------

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return LocalTaskRepository();
});

final goalRepositoryProvider = Provider<GoalRepository>((ref) {
  return LocalGoalRepository(taskRepository: ref.read(taskRepositoryProvider));
});

final namazRepositoryProvider = Provider<NamazRepository>((ref) {
  return LocalNamazRepository();
});

final commentRepositoryProvider = Provider<CommentRepository>((ref) {
  return LocalCommentRepository(taskRepository: ref.read(taskRepositoryProvider));
});

final nightReviewRepositoryProvider = Provider<NightReviewRepository>((ref) {
  return LocalNightReviewRepository();
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return LocalProfileRepository();
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return LocalSettingsRepository();
});

// ---------------------------------------------------------------------------
// Auth & Session State (Persisted Login + Partner Credential Gate)
// ---------------------------------------------------------------------------

class AuthState {
  final bool isInitialized;
  final String? activeUserId; // 'savaira', 'ibrahim', or null

  const AuthState({
    this.isInitialized = false,
    this.activeUserId,
  });

  bool get isLoggedIn => activeUserId != null;

  String get displayName =>
      activeUserId != null ? AuthService.displayNameFor(activeUserId!) : '';

  String get partnerUserId =>
      activeUserId != null ? AuthService.partnerFor(activeUserId!).userId : 'ibrahim';

  String get partnerDisplayName =>
      activeUserId != null ? AuthService.partnerFor(activeUserId!).displayName : 'Ibrahim';

  AuthState copyWith({
    bool? isInitialized,
    String? activeUserId,
    bool clearUser = false,
  }) {
    return AuthState(
      isInitialized: isInitialized ?? this.isInitialized,
      activeUserId: clearUser ? null : (activeUserId ?? this.activeUserId),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;

  AuthNotifier(this._ref) : super(const AuthState()) {
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final savedUserId = await AuthService.getSavedUserId();
    state = AuthState(
      isInitialized: true,
      activeUserId: savedUserId,
    );
  }

  Future<bool> login(String username, String password) async {
    final account = AuthService.verifyLogin(username, password);
    if (account == null) return false;

    await AuthService.saveSession(account.userId);
    _ref.read(user2UnlockedProvider.notifier).state = false;
    state = AuthState(isInitialized: true, activeUserId: account.userId);
    return true;
  }

  Future<void> logout() async {
    await AuthService.clearSession();
    _ref.read(user2UnlockedProvider.notifier).state = false;
    state = const AuthState(isInitialized: true, activeUserId: null);
  }

  bool verifyPartnerCredentials(String username, String password) {
    final activeId = state.activeUserId;
    if (activeId == null) return false;
    return AuthService.verifyPartnerAccess(
      activeUserId: activeId,
      enteredUsername: username,
      enteredPassword: password,
    );
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});

/// Always resets to false whenever the user leaves the User 2 tab or logs out.
final user2UnlockedProvider = StateProvider<bool>((ref) => false);

// ---------------------------------------------------------------------------
// Reactive Data Providers (Scoped to Active User or Partner User)
// ---------------------------------------------------------------------------

final tasksProvider = FutureProvider.family<List<TaskItem>, String>((ref, ownerUserId) async {
  final repo = ref.watch(taskRepositoryProvider);
  final tasks = await repo.getTasks(ownerUserId: ownerUserId);
  tasks.sort((a, b) {
    final dateCompare = a.date.compareTo(b.date);
    if (dateCompare != 0) return dateCompare;
    return DateTimeUtils.parseTimeToMinutes(a.time)
        .compareTo(DateTimeUtils.parseTimeToMinutes(b.time));
  });
  return tasks;
});

final goalsProvider = FutureProvider.family<List<GoalItem>, String>((ref, ownerUserId) async {
  final repo = ref.watch(goalRepositoryProvider);
  return await repo.getGoals(ownerUserId: ownerUserId);
});

final namazProvider = FutureProvider.family<NamazRecord, ({String ownerUserId, String date})>(
  (ref, args) async {
    final repo = ref.watch(namazRepositoryProvider);
    return await repo.getRecordForDate(args.date, ownerUserId: args.ownerUserId);
  },
);

final commentsProvider = FutureProvider.family<List<CommentItem>, String>((ref, taskId) async {
  final repo = ref.watch(commentRepositoryProvider);
  return await repo.getComments(taskId);
});

final nightReviewProvider = FutureProvider.family<NightReview?, ({String ownerUserId, String date})>(
  (ref, args) async {
    final repo = ref.watch(nightReviewRepositoryProvider);
    return await repo.getReviewForDate(args.date, ownerUserId: args.ownerUserId);
  },
);

final profileProvider = FutureProvider.family<UserProfile, String>((ref, userId) async {
  final repo = ref.watch(profileRepositoryProvider);
  return await repo.getProfile(userId: userId);
});

final settingsProvider = FutureProvider.family<UserSettings, String>((ref, userId) async {
  final repo = ref.watch(settingsRepositoryProvider);
  return await repo.getSettings(userId: userId);
});

// ---------------------------------------------------------------------------
// Controller Actions Helper
// ---------------------------------------------------------------------------

class PlannerActions {
  final Ref _ref;
  PlannerActions(this._ref);

  void _invalidateUserData(String ownerUserId) {
    _ref.invalidate(tasksProvider(ownerUserId));
    _ref.invalidate(goalsProvider(ownerUserId));
  }

  Future<void> saveTask(TaskItem task) async {
    final repo = _ref.read(taskRepositoryProvider);
    await repo.saveTask(task);
    if (task.goalId != null) {
      await _ref.read(goalRepositoryProvider).recalculateGoalProgress(task.goalId!);
    }
    _invalidateUserData(task.ownerUserId);
  }

  Future<void> deleteTask(TaskItem task) async {
    final repo = _ref.read(taskRepositoryProvider);
    await repo.deleteTask(task.id);
    if (task.goalId != null) {
      await _ref.read(goalRepositoryProvider).recalculateGoalProgress(task.goalId!);
    }
    _invalidateUserData(task.ownerUserId);
  }

  Future<void> toggleTaskDone(TaskItem task) async {
    final repo = _ref.read(taskRepositoryProvider);
    await repo.toggleTaskDone(task.id);
    if (task.goalId != null) {
      await _ref.read(goalRepositoryProvider).recalculateGoalProgress(task.goalId!);
    }
    _invalidateUserData(task.ownerUserId);
  }

  Future<void> saveGoal(GoalItem goal) async {
    await _ref.read(goalRepositoryProvider).saveGoal(goal);
    _invalidateUserData(goal.ownerUserId);
  }

  Future<void> deleteGoal(GoalItem goal) async {
    await _ref.read(goalRepositoryProvider).deleteGoal(goal.id);
    _invalidateUserData(goal.ownerUserId);
  }

  Future<void> updatePrayerStatus({
    required String ownerUserId,
    required String date,
    required String prayerKey,
    required String status,
  }) async {
    await _ref.read(namazRepositoryProvider).updatePrayerStatus(
          date,
          prayerKey,
          status,
          ownerUserId: ownerUserId,
        );
    _ref.invalidate(namazProvider((ownerUserId: ownerUserId, date: date)));
  }

  Future<void> updatePrayerTime({
    required String ownerUserId,
    required String date,
    required String prayerKey,
    required String newTime,
  }) async {
    await _ref.read(namazRepositoryProvider).updatePrayerTime(
          date,
          prayerKey,
          newTime,
          ownerUserId: ownerUserId,
        );
    _ref.invalidate(namazProvider((ownerUserId: ownerUserId, date: date)));
  }

  Future<void> addComment(CommentItem comment, String taskOwnerUserId) async {
    await _ref.read(commentRepositoryProvider).addComment(comment);
    _ref.invalidate(commentsProvider(comment.taskId));
    _ref.invalidate(tasksProvider(taskOwnerUserId));
  }

  Future<void> updateComment(CommentItem comment) async {
    await _ref.read(commentRepositoryProvider).updateComment(comment);
    _ref.invalidate(commentsProvider(comment.taskId));
  }

  Future<void> deleteComment(CommentItem comment, String taskOwnerUserId) async {
    await _ref.read(commentRepositoryProvider).deleteComment(comment.id);
    _ref.invalidate(commentsProvider(comment.taskId));
    _ref.invalidate(tasksProvider(taskOwnerUserId));
  }

  Future<void> saveNightReview(NightReview review) async {
    await _ref.read(nightReviewRepositoryProvider).saveReview(review);
    _ref.invalidate(nightReviewProvider((ownerUserId: review.ownerUserId, date: review.date)));
  }

  Future<void> saveDisplayName(String userId, String newName) async {
    final repo = _ref.read(profileRepositoryProvider);
    final profile = await repo.getProfile(userId: userId);
    await repo.saveProfile(profile.copyWith(displayName: newName.trim()));
    _ref.invalidate(profileProvider(userId));
  }

  Future<void> saveAvatar(String userId, String imagePath) async {
    final repo = _ref.read(profileRepositoryProvider);
    await repo.saveAvatar(imagePath, userId: userId);
    _ref.invalidate(profileProvider(userId));
  }

  Future<void> saveSettings(UserSettings settings) async {
    await _ref.read(settingsRepositoryProvider).saveSettings(settings);
    _ref.invalidate(settingsProvider(settings.ownerUserId));
  }

  Future<String> exportBackupJson() async {
    final payload = {
      'exportedAt': DateTime.now().toIso8601String(),
      'tasks': await LocalJsonStorage.readJson('tasks.json') ?? [],
      'goals': await LocalJsonStorage.readJson('goals.json') ?? [],
      'namaz': await LocalJsonStorage.readJson('namaz.json') ?? [],
      'comments': await LocalJsonStorage.readJson('comments.json') ?? [],
      'reviews': await LocalJsonStorage.readJson('reviews.json') ?? [],
      'profiles': await LocalJsonStorage.readJson('profiles.json') ?? [],
      'settings': await LocalJsonStorage.readJson('settings.json'),
    };
    final jsonStr = const JsonEncoder.withIndent('  ').convert(payload);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/savaira_backup.json');
      await file.writeAsString(jsonStr, flush: true);
      return file.path;
    } catch (_) {
      return 'savaira_backup.json';
    }
  }
}

final plannerActionsProvider = Provider<PlannerActions>((ref) {
  return PlannerActions(ref);
});
