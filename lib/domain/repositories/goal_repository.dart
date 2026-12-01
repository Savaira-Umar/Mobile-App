import '../models/goal_model.dart';

abstract class GoalRepository {
  Future<List<GoalItem>> getGoals({String? ownerUserId});
  Future<GoalItem?> getGoalById(String id);
  Future<void> saveGoal(GoalItem goal);
  Future<void> deleteGoal(String id);
  Future<void> recalculateGoalProgress(String goalId);
}
