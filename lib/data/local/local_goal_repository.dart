import 'package:intl/intl.dart';
import '../../core/constants/app_users.dart';
import '../../domain/models/goal_model.dart';
import '../../domain/repositories/goal_repository.dart';
import '../../domain/repositories/task_repository.dart';
import 'local_json_storage.dart';

class LocalGoalRepository implements GoalRepository {
  static const String _filename = 'goals.json';
  final TaskRepository _taskRepository;
  List<GoalItem>? _cachedGoals;

  LocalGoalRepository({required TaskRepository taskRepository})
      : _taskRepository = taskRepository;

  Future<List<GoalItem>> _ensureLoaded() async {
    if (_cachedGoals != null) return _cachedGoals!;

    final data = await LocalJsonStorage.readJson(_filename);
    if (data is List) {
      _cachedGoals = data
          .map((item) => GoalItem.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } else {
      _cachedGoals = _createSeedGoals();
      await _persist();
    }

    for (final goal in _cachedGoals!) {
      if (!goal.deleted) {
        await _recalculateProgressInternal(goal.id);
      }
    }

    return _cachedGoals!;
  }

  Future<void> _persist() async {
    if (_cachedGoals == null) return;
    final list = _cachedGoals!.map((g) => g.toJson()).toList();
    await LocalJsonStorage.writeJson(_filename, list);
  }

  Future<void> _recalculateProgressInternal(String goalId) async {
    final tasks = await _taskRepository.getTasks(goalId: goalId);
    final total = tasks.length;
    final completed = tasks.where((t) => t.isDone).length;

    final index = _cachedGoals?.indexWhere((g) => g.id == goalId) ?? -1;
    if (index >= 0) {
      _cachedGoals![index] = _cachedGoals![index].copyWith(
        completedTasks: completed,
        totalTasks: total,
      );
    }
  }

  @override
  Future<List<GoalItem>> getGoals({String? ownerUserId}) async {
    final goals = await _ensureLoaded();
    for (final g in goals) {
      if (!g.deleted && (ownerUserId == null || g.ownerUserId == ownerUserId)) {
        await _recalculateProgressInternal(g.id);
      }
    }
    return goals.where((g) {
      if (g.deleted) return false;
      if (ownerUserId != null && g.ownerUserId != ownerUserId) return false;
      return true;
    }).toList();
  }

  @override
  Future<GoalItem?> getGoalById(String id) async {
    final goals = await _ensureLoaded();
    try {
      return goals.firstWhere((g) => g.id == id && !g.deleted);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveGoal(GoalItem goal) async {
    final goals = await _ensureLoaded();
    final index = goals.indexWhere((g) => g.id == goal.id);
    final now = DateTime.now();

    if (index >= 0) {
      final current = goals[index];
      goals[index] = goal.copyWith(
        updatedAt: now,
        version: current.version + 1,
      );
    } else {
      goals.add(goal.copyWith(
        createdAt: goal.createdAt,
        updatedAt: now,
        version: 1,
      ));
    }
    await _recalculateProgressInternal(goal.id);
    await _persist();
  }

  @override
  Future<void> deleteGoal(String id) async {
    final goals = await _ensureLoaded();
    final index = goals.indexWhere((g) => g.id == id);
    if (index >= 0) {
      goals[index] = goals[index].copyWith(
        deleted: true,
        updatedAt: DateTime.now(),
        version: goals[index].version + 1,
      );
      await _persist();
    }
  }

  @override
  Future<void> recalculateGoalProgress(String goalId) async {
    await _ensureLoaded();
    await _recalculateProgressInternal(goalId);
    await _persist();
  }

  List<GoalItem> _createSeedGoals() {
    final now = DateTime.now();
    final targetDate = DateFormat('yyyy-MM-dd').format(now.add(const Duration(days: 30)));

    return [
      // Savaira initial goals
      GoalItem(
        id: 'goal_sav_english',
        title: 'Improve English',
        description: 'Daily speaking practice and vocabulary reading',
        targetDate: targetDate,
        iconKey: 'book',
        ownerUserId: AppUsers.savairaUid,
        createdAt: now,
        updatedAt: now,
        updatedBy: AppUsers.savairaUid,
      ),
      GoalItem(
        id: 'goal_sav_quran',
        title: 'Quran Recitation',
        description: 'Complete regular recitation with reflection',
        targetDate: targetDate,
        iconKey: 'quran',
        ownerUserId: AppUsers.savairaUid,
        createdAt: now,
        updatedAt: now,
        updatedBy: AppUsers.savairaUid,
      ),
      GoalItem(
        id: 'goal_sav_health',
        title: 'Stay Healthy',
        description: 'Morning brisk walk, hydration & clean eating',
        targetDate: targetDate,
        iconKey: 'fitness',
        ownerUserId: AppUsers.savairaUid,
        createdAt: now,
        updatedAt: now,
        updatedBy: AppUsers.savairaUid,
      ),

      // Ibrahim initial goals
      GoalItem(
        id: 'goal_ibr_arch',
        title: 'Master Software Architecture',
        description: 'Build clean scalable production systems',
        targetDate: targetDate,
        iconKey: 'code',
        ownerUserId: AppUsers.user2Uid,
        createdAt: now,
        updatedAt: now,
        updatedBy: AppUsers.user2Uid,
      ),
      GoalItem(
        id: 'goal_ibr_fit',
        title: 'Consistency & Fitness',
        description: 'Workout 4 times a week & stay energized',
        targetDate: targetDate,
        iconKey: 'fitness',
        ownerUserId: AppUsers.user2Uid,
        createdAt: now,
        updatedAt: now,
        updatedBy: AppUsers.user2Uid,
      ),
    ];
  }
}
