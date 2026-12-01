import '../models/task_model.dart';

abstract class TaskRepository {
  Future<List<TaskItem>> getTasks({String? date, String? goalId, String? ownerUserId});
  Future<TaskItem?> getTaskById(String id);
  Future<void> saveTask(TaskItem task);
  Future<void> deleteTask(String id);
  Future<void> toggleTaskDone(String id);
}
