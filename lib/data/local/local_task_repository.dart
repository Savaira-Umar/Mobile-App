import 'package:intl/intl.dart';
import '../../core/constants/app_users.dart';
import '../../domain/models/task_model.dart';
import '../../domain/repositories/task_repository.dart';
import 'local_json_storage.dart';

class LocalTaskRepository implements TaskRepository {
  static const String _filename = 'tasks.json';
  List<TaskItem>? _cachedTasks;

  Future<List<TaskItem>> _ensureLoaded() async {
    if (_cachedTasks != null) return _cachedTasks!;

    final data = await LocalJsonStorage.readJson(_filename);
    if (data is List) {
      _cachedTasks = data
          .map((item) => TaskItem.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } else {
      _cachedTasks = _createSeedTasks();
      await _persist();
    }
    return _cachedTasks!;
  }

  Future<void> _persist() async {
    if (_cachedTasks == null) return;
    final list = _cachedTasks!.map((t) => t.toJson()).toList();
    await LocalJsonStorage.writeJson(_filename, list);
  }

  @override
  Future<List<TaskItem>> getTasks({String? date, String? goalId, String? ownerUserId}) async {
    final tasks = await _ensureLoaded();
    return tasks.where((t) {
      if (t.deleted) return false;
      if (ownerUserId != null && t.ownerUserId != ownerUserId) return false;
      if (date != null && t.date != date) return false;
      if (goalId != null && t.goalId != goalId) return false;
      return true;
    }).toList();
  }

  @override
  Future<TaskItem?> getTaskById(String id) async {
    final tasks = await _ensureLoaded();
    try {
      return tasks.firstWhere((t) => t.id == id && !t.deleted);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveTask(TaskItem task) async {
    final tasks = await _ensureLoaded();
    final index = tasks.indexWhere((t) => t.id == task.id);
    final now = DateTime.now();

    if (index >= 0) {
      final current = tasks[index];
      tasks[index] = task.copyWith(
        updatedAt: now,
        version: current.version + 1,
      );
    } else {
      tasks.add(task.copyWith(
        createdAt: task.createdAt,
        updatedAt: now,
        version: 1,
      ));
    }
    await _persist();
  }

  @override
  Future<void> deleteTask(String id) async {
    final tasks = await _ensureLoaded();
    final index = tasks.indexWhere((t) => t.id == id);
    if (index >= 0) {
      tasks[index] = tasks[index].copyWith(
        deleted: true,
        updatedAt: DateTime.now(),
        version: tasks[index].version + 1,
      );
      await _persist();
    }
  }

  @override
  Future<void> toggleTaskDone(String id) async {
    final tasks = await _ensureLoaded();
    final index = tasks.indexWhere((t) => t.id == id);
    if (index >= 0) {
      final current = tasks[index];
      final newDone = !current.isDone;
      tasks[index] = current.copyWith(
        isDone: newDone,
        isDue: newDone ? false : current.isDue,
        updatedAt: DateTime.now(),
        version: current.version + 1,
      );
      await _persist();
    }
  }

  List<TaskItem> _createSeedTasks() {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final now = DateTime.now();

    return [
      // Savaira initial tasks
      TaskItem(
        id: 'task_sav_1',
        title: 'Morning Walk & Exercise',
        description: 'Brisk 20-min walk followed by stretching',
        time: '06:30 AM',
        date: today,
        iconKey: 'walk',
        isDone: true,
        goalId: 'goal_sav_health',
        goalTitle: 'Stay Healthy',
        reminderMinutes: 10,
        ownerUserId: AppUsers.savairaUid,
        createdAt: now,
        updatedAt: now,
        updatedBy: AppUsers.savairaUid,
      ),
      TaskItem(
        id: 'task_sav_2',
        title: 'Study English Vocabulary',
        description: 'Review 20 new words & speak aloud',
        time: '09:00 AM',
        date: today,
        iconKey: 'book',
        isDone: false,
        isDue: true,
        goalId: 'goal_sav_english',
        goalTitle: 'Improve English',
        reminderMinutes: 15,
        ownerUserId: AppUsers.savairaUid,
        createdAt: now,
        updatedAt: now,
        updatedBy: AppUsers.savairaUid,
      ),
      TaskItem(
        id: 'task_sav_3',
        title: 'Read Quran & Tafseer',
        description: 'Surah Mulk and reflection notes',
        time: '01:30 PM',
        date: today,
        iconKey: 'quran',
        isDone: false,
        goalId: 'goal_sav_quran',
        goalTitle: 'Quran Recitation',
        reminderMinutes: 5,
        ownerUserId: AppUsers.savairaUid,
        createdAt: now,
        updatedAt: now,
        updatedBy: AppUsers.savairaUid,
      ),
      TaskItem(
        id: 'task_sav_4',
        title: 'Hydrate (2L Water)',
        description: 'Track water intake through the day',
        time: '04:00 PM',
        date: today,
        iconKey: 'water',
        isDone: false,
        goalId: 'goal_sav_health',
        goalTitle: 'Stay Healthy',
        reminderMinutes: 0,
        ownerUserId: AppUsers.savairaUid,
        createdAt: now,
        updatedAt: now,
        updatedBy: AppUsers.savairaUid,
      ),

      // Ibrahim initial tasks
      TaskItem(
        id: 'task_ibr_1',
        title: 'Deep Work: System Architecture',
        description: 'Finish design review and documentation',
        time: '09:30 AM',
        date: today,
        iconKey: 'code',
        isDone: true,
        goalId: 'goal_ibr_arch',
        goalTitle: 'Master Software Architecture',
        reminderMinutes: 10,
        ownerUserId: AppUsers.user2Uid,
        createdAt: now,
        updatedAt: now,
        updatedBy: AppUsers.user2Uid,
      ),
      TaskItem(
        id: 'task_ibr_2',
        title: 'Evening Gym & Cardio',
        description: '40 min strength + treadmill run',
        time: '06:00 PM',
        date: today,
        iconKey: 'fitness',
        isDone: false,
        isDue: false,
        goalId: 'goal_ibr_fit',
        goalTitle: 'Consistency & Fitness',
        reminderMinutes: 15,
        ownerUserId: AppUsers.user2Uid,
        createdAt: now,
        updatedAt: now,
        updatedBy: AppUsers.user2Uid,
      ),
      TaskItem(
        id: 'task_ibr_3',
        title: 'Night Quran Reading',
        description: 'Read 2 pages before sleep',
        time: '09:30 PM',
        date: today,
        iconKey: 'quran',
        isDone: false,
        reminderMinutes: 10,
        ownerUserId: AppUsers.user2Uid,
        createdAt: now,
        updatedAt: now,
        updatedBy: AppUsers.user2Uid,
      ),
    ];
  }
}
