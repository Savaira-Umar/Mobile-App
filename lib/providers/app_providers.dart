import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../core/constants/app_users.dart';
import '../core/constants/auto_icons.dart';
import '../core/services/notification_service.dart';
import '../core/utils/date_time_utils.dart';
import '../core/utils/quantity_detector.dart';
import '../core/widgets/sync_badge.dart';
import '../data/firestore/firestore_comment_repository.dart';
import '../data/firestore/firestore_goal_repository.dart';
import '../data/firestore/firestore_namaz_repository.dart';
import '../data/firestore/firestore_night_review_repository.dart';
import '../data/firestore/firestore_profile_repository.dart';
import '../data/firestore/firestore_settings_repository.dart';
import '../data/firestore/firestore_sync_helper.dart';
import '../data/firestore/firestore_task_repository.dart';
import '../data/local/local_comment_repository.dart';
import '../data/local/local_goal_repository.dart';
import '../data/local/local_namaz_repository.dart';
import '../data/local/local_night_review_repository.dart';
import '../data/local/local_profile_repository.dart';
import '../data/local/local_settings_repository.dart';
import '../data/local/local_task_repository.dart';
import '../data/migration/local_to_firestore_migrator.dart';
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

/// Allows widget tests to run offline without live Firebase native bindings.
final useFirebaseProvider = Provider<bool>((ref) => true);

// ---------------------------------------------------------------------------
// Repository Providers (Firestore in production, Local fallback in tests)
// ---------------------------------------------------------------------------

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  if (ref.watch(useFirebaseProvider)) {
    return FirestoreTaskRepository();
  }
  return LocalTaskRepository();
});

final goalRepositoryProvider = Provider<GoalRepository>((ref) {
  if (ref.watch(useFirebaseProvider)) {
    return FirestoreGoalRepository();
  }
  return LocalGoalRepository(taskRepository: ref.read(taskRepositoryProvider));
});

final namazRepositoryProvider = Provider<NamazRepository>((ref) {
  if (ref.watch(useFirebaseProvider)) {
    return FirestoreNamazRepository();
  }
  return LocalNamazRepository();
});

final commentRepositoryProvider = Provider<CommentRepository>((ref) {
  if (ref.watch(useFirebaseProvider)) {
    return FirestoreCommentRepository();
  }
  return LocalCommentRepository(taskRepository: ref.read(taskRepositoryProvider));
});

final nightReviewRepositoryProvider = Provider<NightReviewRepository>((ref) {
  if (ref.watch(useFirebaseProvider)) {
    return FirestoreNightReviewRepository();
  }
  return LocalNightReviewRepository();
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  if (ref.watch(useFirebaseProvider)) {
    return FirestoreProfileRepository();
  }
  return LocalProfileRepository();
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  if (ref.watch(useFirebaseProvider)) {
    return FirestoreSettingsRepository();
  }
  return LocalSettingsRepository();
});

// ---------------------------------------------------------------------------
// Auth & Session State (Firebase Auth Email/Password - Zero hardcoded secrets)
// ---------------------------------------------------------------------------

class AuthState {
  final bool isInitialized;
  final String? activeUserId;
  final String? email;
  final String? authError;

  const AuthState({
    this.isInitialized = false,
    this.activeUserId,
    this.email,
    this.authError,
  });

  bool get isLoggedIn => activeUserId != null;

  String get partnerUid => activeUserId != null
      ? AppUsers.partnerUidFor(activeUserId!)
      : AppUsers.user2Uid;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AuthState &&
            runtimeType == other.runtimeType &&
            isInitialized == other.isInitialized &&
            activeUserId == other.activeUserId &&
            email == other.email &&
            authError == other.authError;
  }

  @override
  int get hashCode =>
      Object.hash(isInitialized, activeUserId, email, authError);
}

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;
  StreamSubscription<User?>? _authSub;

  AuthNotifier(this._ref) : super(const AuthState()) {
    _init();
  }

  void _init() {
    if (!_ref.read(useFirebaseProvider)) {
      state = const AuthState(isInitialized: true, activeUserId: null);
      return;
    }

    try {
      final auth = FirebaseAuth.instance;
      final current = auth.currentUser;
      if (current != null && AppUsers.isAllowedUid(current.uid)) {
        state = AuthState(
          isInitialized: true,
          activeUserId: current.uid,
          email: current.email,
        );
        LocalToFirestoreMigrator.runIfNeeded(current.uid);
      } else {
        state = const AuthState(isInitialized: true, activeUserId: null);
      }

      _authSub = auth.authStateChanges().listen((user) async {
        if (user == null) {
          _ref.read(user2UnlockedProvider.notifier).state = false;
          state = const AuthState(isInitialized: true, activeUserId: null);
          return;
        }
        if (!AppUsers.isAllowedUid(user.uid)) {
          await auth.signOut();
          state = const AuthState(
            isInitialized: true,
            activeUserId: null,
            authError: 'This account is not authorized for Ourday.',
          );
          return;
        }
        state = AuthState(
          isInitialized: true,
          activeUserId: user.uid,
          email: user.email,
        );
        unawaited(LocalToFirestoreMigrator.runIfNeeded(user.uid));
      });
    } catch (_) {
      state = const AuthState(isInitialized: true, activeUserId: null);
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<String?> login(String email, String password) async {
    if (!_ref.read(useFirebaseProvider)) {
      // Used only in isolated widget tests
      state = AuthState(
        isInitialized: true,
        activeUserId: AppUsers.savairaUid,
        email: email.trim(),
      );
      return null;
    }

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      final user = credential.user;
      if (user == null || !AppUsers.isAllowedUid(user.uid)) {
        await FirebaseAuth.instance.signOut();
        return 'Account not authorized for Ourday.';
      }
      await LocalToFirestoreMigrator.runIfNeeded(user.uid);
      _ref.read(user2UnlockedProvider.notifier).state = false;
      state = AuthState(
        isInitialized: true,
        activeUserId: user.uid,
        email: user.email,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Invalid email or password.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'network-request-failed':
          return 'Network unavailable. Check your internet connection.';
        case 'too-many-requests':
          return 'Too many login attempts. Try again shortly.';
        default:
          return e.message ?? 'Login failed. Please try again.';
      }
    } catch (e) {
      return 'Login failed: $e';
    }
  }

  Future<void> logout() async {
    _ref.read(user2UnlockedProvider.notifier).state = false;
    if (_ref.read(useFirebaseProvider)) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
    state = const AuthState(isInitialized: true, activeUserId: null);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});

/// Always resets to false whenever leaving User 2 tab or logging out.
final user2UnlockedProvider = StateProvider<bool>((ref) => false);

/// Live sync badge status (Synced / Syncing / Offline).
final syncStatusProvider = StreamProvider<SyncStatus>((ref) {
  final notifier = FirestoreSyncHelper.instance.statusNotifier;
  final controller = StreamController<SyncStatus>();
  controller.add(notifier.value);
  void listener() {
    if (!controller.isClosed) {
      controller.add(notifier.value);
    }
  }
  notifier.addListener(listener);
  ref.onDispose(() {
    notifier.removeListener(listener);
    controller.close();
  });
  return controller.stream;
});

// ---------------------------------------------------------------------------
// Reactive Live Stream Providers (Auto-refresh & Reschedule on Sync)
// ---------------------------------------------------------------------------

final tasksProvider = StreamProvider.family<List<TaskItem>, String>((ref, ownerUserId) {
  final repo = ref.watch(taskRepositoryProvider);
  final activeUid = ref.watch(authProvider).activeUserId;

  if (repo is FirestoreTaskRepository) {
    return repo.watchTasks(ownerUserId: ownerUserId).map((tasks) {
      tasks.sort((a, b) {
        final dateCompare = a.date.compareTo(b.date);
        if (dateCompare != 0) return dateCompare;
        return DateTimeUtils.parseTimeToMinutes(a.time)
            .compareTo(DateTimeUtils.parseTimeToMinutes(b.time));
      });
      // Automatically keep local reminders & morning summary in sync whenever tasks change
      if (ownerUserId == activeUid) {
        ref.read(settingsRepositoryProvider).getSettings(userId: ownerUserId).then(
              (settings) =>
                  NotificationService.instance.syncAllForUser(tasks, settings),
            );
      }
      return tasks;
    });
  }

  return Stream.fromFuture(repo.getTasks(ownerUserId: ownerUserId).then((tasks) {
    tasks.sort((a, b) {
      final dateCompare = a.date.compareTo(b.date);
      if (dateCompare != 0) return dateCompare;
      return DateTimeUtils.parseTimeToMinutes(a.time)
          .compareTo(DateTimeUtils.parseTimeToMinutes(b.time));
    });
    return tasks;
  }));
});

final goalsProvider = StreamProvider.family<List<GoalItem>, String>((ref, ownerUserId) {
  final repo = ref.watch(goalRepositoryProvider);
  final tasks = ref.watch(tasksProvider(ownerUserId)).valueOrNull ?? [];

  List<GoalItem> enrichProgress(List<GoalItem> goals) {
    return goals.map((goal) {
      final linked = tasks.where((t) => t.goalId == goal.id).toList();
      if (linked.isEmpty) return goal.copyWith(completedTasks: 0, totalTasks: 0);
      final done = linked.where((t) => t.isDone).length;
      return goal.copyWith(completedTasks: done, totalTasks: linked.length);
    }).toList();
  }

  if (repo is FirestoreGoalRepository) {
    return repo.watchGoals(ownerUserId: ownerUserId).map(enrichProgress);
  }
  return Stream.fromFuture(repo.getGoals(ownerUserId: ownerUserId).then(enrichProgress));
});

final namazProvider = StreamProvider.family<NamazRecord, ({String ownerUserId, String date})>(
  (ref, args) {
    final repo = ref.watch(namazRepositoryProvider);
    if (repo is FirestoreNamazRepository) {
      return repo.watchRecordForDate(args.date, ownerUserId: args.ownerUserId);
    }
    return Stream.fromFuture(
      repo.getRecordForDate(args.date, ownerUserId: args.ownerUserId),
    );
  },
);

final commentsProvider = StreamProvider.family<List<CommentItem>, String>((ref, taskId) {
  final repo = ref.watch(commentRepositoryProvider);
  if (repo is FirestoreCommentRepository) {
    return repo.watchComments(taskId);
  }
  return Stream.fromFuture(repo.getComments(taskId));
});

final nightReviewProvider = StreamProvider.family<NightReview?, ({String ownerUserId, String date})>(
  (ref, args) {
    final repo = ref.watch(nightReviewRepositoryProvider);
    if (repo is FirestoreNightReviewRepository) {
      return repo.watchReviewForDate(args.date, ownerUserId: args.ownerUserId);
    }
    return Stream.fromFuture(
      repo.getReviewForDate(args.date, ownerUserId: args.ownerUserId),
    );
  },
);

final profileProvider = StreamProvider.family<UserProfile, String>((ref, userId) {
  final repo = ref.watch(profileRepositoryProvider);
  if (repo is FirestoreProfileRepository) {
    return repo.watchProfile(userId);
  }
  return Stream.fromFuture(repo.getProfile(userId: userId));
});

final settingsProvider = StreamProvider.family<UserSettings, String>((ref, userId) {
  final repo = ref.watch(settingsRepositoryProvider);
  final activeUid = ref.watch(authProvider).activeUserId;

  if (repo is FirestoreSettingsRepository) {
    return repo.watchSettings(userId).map((settings) {
      if (userId == activeUid) {
        ref.read(taskRepositoryProvider).getTasks(ownerUserId: userId).then(
              (tasks) =>
                  NotificationService.instance.syncAllForUser(tasks, settings),
            );
      }
      return settings;
    });
  }
  return Stream.fromFuture(repo.getSettings(userId: userId));
});

// ---------------------------------------------------------------------------
// Controller Actions Helper
// ---------------------------------------------------------------------------

class PlannerActions {
  final Ref _ref;
  PlannerActions(this._ref);

  void _invalidateLocalIfNeeded(String ownerUserId) {
    if (!_ref.read(useFirebaseProvider)) {
      _ref.invalidate(tasksProvider(ownerUserId));
      _ref.invalidate(goalsProvider(ownerUserId));
    }
  }

  Future<void> saveTask(TaskItem task) async {
    final repo = _ref.read(taskRepositoryProvider);
    await repo.saveTask(task);
    if (task.goalId != null) {
      await _ref.read(goalRepositoryProvider).recalculateGoalProgress(task.goalId!);
    }
    final settings = await _ref
        .read(settingsRepositoryProvider)
        .getSettings(userId: task.ownerUserId);
    await NotificationService.instance.scheduleTaskReminder(task, settings);
    _invalidateLocalIfNeeded(task.ownerUserId);
  }

  Future<void> deleteTask(TaskItem task) async {
    final repo = _ref.read(taskRepositoryProvider);
    await repo.deleteTask(task.id);
    if (task.goalId != null) {
      await _ref.read(goalRepositoryProvider).recalculateGoalProgress(task.goalId!);
    }
    await NotificationService.instance.cancelTaskReminder(task.id);
    _invalidateLocalIfNeeded(task.ownerUserId);
  }

  Future<void> toggleTaskDone(TaskItem task) async {
    final repo = _ref.read(taskRepositoryProvider);
    await repo.toggleTaskDone(task.id);
    if (task.goalId != null) {
      await _ref.read(goalRepositoryProvider).recalculateGoalProgress(task.goalId!);
    }
    final updated = await repo.getTaskById(task.id);
    if (updated != null) {
      final settings = await _ref
          .read(settingsRepositoryProvider)
          .getSettings(userId: task.ownerUserId);
      await NotificationService.instance.scheduleTaskReminder(updated, settings);
    }
    _invalidateLocalIfNeeded(task.ownerUserId);
  }

  Future<void> shiftTaskToDate(
    TaskItem task,
    String targetDate, {
    bool isAuto = false,
  }) async {
    final now = DateTime.now();
    final updated = task.copyWith(
      date: targetDate,
      isDone: false,
      isSkipped: false,
      shiftedFromDate: task.date,
      isAutoShifted: isAuto,
      updatedAt: now,
      updatedBy: task.ownerUserId,
      version: task.version + 1,
    );
    await saveTask(updated);
  }

  Future<void> updateTaskCount(TaskItem task, int newCount) async {
    final target = task.targetCount ?? 0;
    if (target <= 0) return;
    final clamped = newCount.clamp(0, target);
    final now = DateTime.now();
    final updated = task.copyWith(
      completedCount: clamped,
      isDone: clamped >= target,
      updatedAt: now,
      updatedBy: task.ownerUserId,
      version: task.version + 1,
    );
    await saveTask(updated);
  }

  /// Records partial progress on today's task and shifts the remaining count to targetDate (default tomorrow).
  Future<void> shiftRemainingQuantity(
    TaskItem task, {
    int? completedCount,
    String? targetDate,
  }) async {
    final target = task.targetCount ?? 0;
    final doneCount = (completedCount ?? task.completedCount).clamp(0, target);
    final remaining = (target - doneCount).clamp(0, target);
    final now = DateTime.now();

    if (remaining <= 0) {
      await saveTask(
        task.copyWith(
          completedCount: target,
          isDone: true,
          updatedAt: now,
          updatedBy: task.ownerUserId,
          version: task.version + 1,
        ),
      );
      return;
    }

    final baseDate = DateTimeUtils.parseStorageDate(task.date);
    final nextDateStr = targetDate ??
        DateTimeUtils.toStorageDate(baseDate.add(const Duration(days: 1)));

    // Create remaining task on the chosen date
    final nextTask = task.copyWith(
      id: 'task_${now.millisecondsSinceEpoch}_rem',
      date: nextDateStr,
      targetCount: remaining,
      completedCount: 0,
      isDone: false,
      isDaily: false,
      shiftedFromDate: task.date,
      isAutoShifted: false,
      createdAt: now,
      updatedAt: now,
      version: 1,
    );
    await saveTask(nextTask);

    // Record today's completed portion and mark done so it leaves today's pending list
    final updatedToday = task.copyWith(
      targetCount: doneCount,
      completedCount: doneCount,
      isDone: true,
      updatedAt: now,
      version: task.version + 1,
    );
    await saveTask(updatedToday);
  }

  /// Ensures daily must-do tasks exist for the given date (no duplicates).
  Future<void> ensureDailyInstancesForDate(String userId, String targetDate) async {
    final repo = _ref.read(taskRepositoryProvider);
    final allTasks = await repo.getTasks(ownerUserId: userId);
    final dailyTemplates = allTasks
        .where((t) => !t.deleted && t.isDaily && t.dailyTemplateId == null)
        .toList();
    if (dailyTemplates.isEmpty) return;

    final existingForDate = allTasks
        .where((t) => !t.deleted && t.date == targetDate)
        .toList();

    final now = DateTime.now();
    for (final tpl in dailyTemplates) {
      if (tpl.date == targetDate) continue;
      final alreadyExists = existingForDate.any(
        (t) => t.dailyTemplateId == tpl.id || (t.isDaily && t.title == tpl.title),
      );
      if (alreadyExists) continue;

      final instance = tpl.copyWith(
        id: 'daily_${tpl.id}_$targetDate',
        date: targetDate,
        dailyTemplateId: tpl.id,
        isDone: false,
        isDue: false,
        isSkipped: false,
        completedCount: 0,
        clearShifted: true,
        commentCount: 0,
        createdAt: now,
        updatedAt: now,
        updatedBy: userId,
        version: 1,
      );
      await repo.saveTask(instance);
    }
    _invalidateLocalIfNeeded(userId);
  }

  /// Automatically shifts unfinished tasks from past dates to today.
  /// Returns the count of tasks auto-shifted.
  Future<int> autoRolloverMissedTasks(String userId) async {
    final todayStr = DateTimeUtils.todayStorageDate();
    final repo = _ref.read(taskRepositoryProvider);
    final allTasks = await repo.getTasks(ownerUserId: userId);
    final missed = allTasks.where((t) {
      if (t.deleted || t.isDone || t.isSkipped || t.isDaily) return false;
      return t.date.isNotEmpty && t.date.compareTo(todayStr) < 0;
    }).toList();

    if (missed.isEmpty) return 0;

    final now = DateTime.now();
    for (final task in missed) {
      final shifted = task.copyWith(
        date: todayStr,
        shiftedFromDate: task.date,
        isAutoShifted: true,
        updatedAt: now,
        updatedBy: userId,
        version: task.version + 1,
      );
      await repo.saveTask(shifted);
    }
    _invalidateLocalIfNeeded(userId);
    return missed.length;
  }

  /// Assigns a new task to the partner user. Assignee chooses their own time.
  Future<void> assignTaskToPartner({
    required String fromUserId,
    required String fromUserName,
    required String toUserId,
    required String title,
    String description = '',
    required String date,
    int? durationMinutes,
    int? targetCount,
    String? unitLabel,
    String? iconKey,
  }) async {
    final now = DateTime.now();
    final detectedQty = targetCount == null
        ? QuantityDetector.detectFromTitle(title)
        : null;
    final detectedDur = durationMinutes ?? QuantityDetector.detectDurationMinutes(title);
    final resolvedIcon = iconKey ?? AutoIcons.matchTitle(title);

    final task = TaskItem(
      id: 'task_assign_${now.millisecondsSinceEpoch}',
      title: title.trim(),
      description: description.trim(),
      time: '09:00 AM',
      date: date,
      iconKey: resolvedIcon,
      isDone: false,
      durationMinutes: detectedDur,
      targetCount: targetCount ?? detectedQty?.count,
      completedCount: 0,
      unitLabel: unitLabel ?? detectedQty?.unit,
      assignedByUserId: fromUserId,
      assignedByName: fromUserName,
      needsTimeSelection: true,
      ownerUserId: toUserId,
      createdAt: now,
      updatedAt: now,
      updatedBy: fromUserId,
      version: 1,
    );
    await _ref.read(taskRepositoryProvider).saveTask(task);
    _invalidateLocalIfNeeded(toUserId);
  }

  Future<void> resolveTaskConflict(TaskItem task, {required bool keepMine}) async {
    final repo = _ref.read(taskRepositoryProvider);
    if (repo is FirestoreTaskRepository) {
      await repo.resolveConflict(task, keepMine: keepMine);
    }
  }

  Future<void> saveGoal(GoalItem goal) async {
    await _ref.read(goalRepositoryProvider).saveGoal(goal);
    _invalidateLocalIfNeeded(goal.ownerUserId);
  }

  Future<void> deleteGoal(GoalItem goal) async {
    await _ref.read(goalRepositoryProvider).deleteGoal(goal.id);
    _invalidateLocalIfNeeded(goal.ownerUserId);
  }

  Future<void> resolveGoalConflict(GoalItem goal, {required bool keepMine}) async {
    final repo = _ref.read(goalRepositoryProvider);
    if (repo is FirestoreGoalRepository) {
      await repo.resolveConflict(goal, keepMine: keepMine);
    }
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
    if (!_ref.read(useFirebaseProvider)) {
      _ref.invalidate(namazProvider((ownerUserId: ownerUserId, date: date)));
    }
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
    if (!_ref.read(useFirebaseProvider)) {
      _ref.invalidate(namazProvider((ownerUserId: ownerUserId, date: date)));
    }
  }

  Future<void> addComment(CommentItem comment, String taskOwnerUserId) async {
    await _ref.read(commentRepositoryProvider).addComment(comment);
    if (!_ref.read(useFirebaseProvider)) {
      _ref.invalidate(commentsProvider(comment.taskId));
      _ref.invalidate(tasksProvider(taskOwnerUserId));
    }
  }

  Future<void> updateComment(CommentItem comment) async {
    await _ref.read(commentRepositoryProvider).updateComment(comment);
    if (!_ref.read(useFirebaseProvider)) {
      _ref.invalidate(commentsProvider(comment.taskId));
    }
  }

  Future<void> deleteComment(CommentItem comment, String taskOwnerUserId) async {
    await _ref.read(commentRepositoryProvider).deleteComment(comment.id);
    if (!_ref.read(useFirebaseProvider)) {
      _ref.invalidate(commentsProvider(comment.taskId));
      _ref.invalidate(tasksProvider(taskOwnerUserId));
    }
  }

  Future<void> saveNightReview(NightReview review) async {
    await _ref.read(nightReviewRepositoryProvider).saveReview(review);
    if (!_ref.read(useFirebaseProvider)) {
      _ref.invalidate(nightReviewProvider(
          (ownerUserId: review.ownerUserId, date: review.date)));
    }
  }

  Future<void> saveDisplayName(String userId, String newName) async {
    final repo = _ref.read(profileRepositoryProvider);
    final profile = await repo.getProfile(userId: userId);
    await repo.saveProfile(profile.copyWith(displayName: newName.trim()));
    if (!_ref.read(useFirebaseProvider)) {
      _ref.invalidate(profileProvider(userId));
    }
  }

  Future<void> saveAvatarBase64(String userId, String base64Data) async {
    await _ref
        .read(profileRepositoryProvider)
        .saveAvatarBase64(base64Data, userId: userId);
    if (!_ref.read(useFirebaseProvider)) {
      _ref.invalidate(profileProvider(userId));
    }
  }

  Future<void> setupUser2Gate(String ownerUserId, String name, String pin) async {
    await _ref
        .read(profileRepositoryProvider)
        .setupUser2(name, pin, ownerUserId: ownerUserId);
    if (!_ref.read(useFirebaseProvider)) {
      _ref.invalidate(profileProvider(ownerUserId));
    }
  }

  Future<bool> verifyUser2Gate(
      String ownerUserId, String name, String pin) async {
    return _ref
        .read(profileRepositoryProvider)
        .verifyUser2Credentials(name, pin, ownerUserId: ownerUserId);
  }

  Future<void> saveSettings(UserSettings settings) async {
    await _ref.read(settingsRepositoryProvider).saveSettings(settings);
    final tasks = await _ref
        .read(taskRepositoryProvider)
        .getTasks(ownerUserId: settings.ownerUserId);
    await NotificationService.instance.syncAllForUser(tasks, settings);
    if (!_ref.read(useFirebaseProvider)) {
      _ref.invalidate(settingsProvider(settings.ownerUserId));
    }
  }

  Future<void> syncUserNotifications(String userId) async {
    final settings =
        await _ref.read(settingsRepositoryProvider).getSettings(userId: userId);
    final tasks =
        await _ref.read(taskRepositoryProvider).getTasks(ownerUserId: userId);
    await NotificationService.instance.syncAllForUser(tasks, settings);
  }

  Future<String> exportBackupJson(String userId) async {
    final tasks =
        await _ref.read(taskRepositoryProvider).getTasks(ownerUserId: userId);
    final goals =
        await _ref.read(goalRepositoryProvider).getGoals(ownerUserId: userId);
    final profile =
        await _ref.read(profileRepositoryProvider).getProfile(userId: userId);
    final settings =
        await _ref.read(settingsRepositoryProvider).getSettings(userId: userId);

    final payload = {
      'app': 'Ourday',
      'exportedAt': DateTime.now().toIso8601String(),
      'ownerUserId': userId,
      'profile': profile.toJson(),
      'settings': settings.toJson(),
      'goals': goals.map((g) => g.toJson()).toList(),
      'tasks': tasks.map((t) => t.toJson()).toList(),
    };
    final jsonStr = const JsonEncoder.withIndent('  ').convert(payload);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/ourday_backup.json');
      await file.writeAsString(jsonStr, flush: true);
      return file.path;
    } catch (_) {
      return 'ourday_backup.json';
    }
  }
}

final plannerActionsProvider = Provider<PlannerActions>((ref) {
  return PlannerActions(ref);
});
