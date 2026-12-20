import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savaira/core/constants/app_users.dart';
import 'package:savaira/core/services/notification_service.dart';
import 'package:savaira/core/utils/quantity_detector.dart';
import 'package:savaira/domain/models/task_model.dart';
import 'package:savaira/domain/models/user_settings_model.dart';
import 'package:savaira/domain/repositories/settings_repository.dart';
import 'package:savaira/domain/repositories/task_repository.dart';
import 'package:savaira/providers/app_providers.dart';

class _InMemoryTaskRepo implements TaskRepository {
  final Map<String, TaskItem> store = {};

  @override
  Future<void> deleteTask(String id) async {
    final existing = store[id];
    if (existing != null) store[id] = existing.copyWith(deleted: true);
  }

  @override
  Future<TaskItem?> getTaskById(String id) async => store[id];

  @override
  Future<List<TaskItem>> getTasks({
    String? date,
    String? goalId,
    String? ownerUserId,
  }) async {
    return store.values.where((t) {
      if (t.deleted) return false;
      if (ownerUserId != null && t.ownerUserId != ownerUserId) return false;
      if (date != null && t.date != date) return false;
      if (goalId != null && t.goalId != goalId) return false;
      return true;
    }).toList();
  }

  @override
  Future<void> saveTask(TaskItem task) async {
    store[task.id] = task;
  }

  @override
  Future<void> toggleTaskDone(String id) async {
    final existing = store[id];
    if (existing != null) {
      store[id] = existing.copyWith(isDone: !existing.isDone);
    }
  }
}

class _DummySettingsRepo implements SettingsRepository {
  @override
  Future<UserSettings> getSettings({String? userId}) async =>
      UserSettings.defaults(ownerUserId: userId ?? AppUsers.savairaUid);

  @override
  Future<void> saveSettings(UserSettings settings) async {}
}

void main() {
  setUp(() {
    NotificationService.disableInTests = true;
  });

  test('QuantityDetector detects certificates and glasses', () {
    final cert = QuantityDetector.detectFromTitle('Do 2 certificates');
    expect(cert, isNotNull);
    expect(cert!.count, 2);
    expect(cert.unit, 'certificates');

    final water = QuantityDetector.detectFromTitle('Drink 5 glass water');
    expect(water, isNotNull);
    expect(water!.count, 5);
    expect(water.unit, 'glass');
  });

  test('assignTaskToPartner creates task owned by partner with auto quantity & needsTimeSelection', () async {
    final repo = _InMemoryTaskRepo();
    final container = ProviderContainer(
      overrides: [
        useFirebaseProvider.overrideWithValue(false),
        taskRepositoryProvider.overrideWithValue(repo),
        settingsRepositoryProvider.overrideWithValue(_DummySettingsRepo()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(plannerActionsProvider).assignTaskToPartner(
          fromUserId: AppUsers.savairaUid,
          fromUserName: 'Savaira',
          toUserId: AppUsers.user2Uid,
          title: 'Complete 2 certificates',
          description: 'Before weekend',
          date: '2026-12-20',
        );

    final partnerTasks = await repo.getTasks(ownerUserId: AppUsers.user2Uid);
    expect(partnerTasks.length, 1);
    final t = partnerTasks.first;
    expect(t.ownerUserId, AppUsers.user2Uid);
    expect(t.assignedByUserId, AppUsers.savairaUid);
    expect(t.assignedByName, 'Savaira');
    expect(t.needsTimeSelection, isTrue);
    expect(t.targetCount, 2);
    expect(t.unitLabel, 'certificates');
  });

  test('shiftRemainingQuantity marks 1 done today and moves remaining 1 to selected date', () async {
    final repo = _InMemoryTaskRepo();
    final now = DateTime.now();
    final initial = TaskItem(
      id: 't1',
      title: 'Do 2 certificates',
      time: '10:00 AM',
      date: '2026-12-20',
      iconKey: 'book',
      targetCount: 2,
      completedCount: 0,
      unitLabel: 'certificates',
      ownerUserId: AppUsers.savairaUid,
      createdAt: now,
      updatedAt: now,
      updatedBy: AppUsers.savairaUid,
    );
    await repo.saveTask(initial);

    final container = ProviderContainer(
      overrides: [
        useFirebaseProvider.overrideWithValue(false),
        taskRepositoryProvider.overrideWithValue(repo),
        settingsRepositoryProvider.overrideWithValue(_DummySettingsRepo()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(plannerActionsProvider).shiftRemainingQuantity(
          initial,
          completedCount: 1,
          targetDate: '2026-12-22',
        );

    final todayTask = await repo.getTaskById('t1');
    expect(todayTask, isNotNull);
    expect(todayTask!.isDone, isTrue);
    expect(todayTask.targetCount, 1);
    expect(todayTask.completedCount, 1);

    final futureTasks = await repo.getTasks(date: '2026-12-22');
    expect(futureTasks.length, 1);
    expect(futureTasks.first.isDone, isFalse);
    expect(futureTasks.first.targetCount, 1);
    expect(futureTasks.first.shiftedFromDate, '2026-12-20');
  });
}
