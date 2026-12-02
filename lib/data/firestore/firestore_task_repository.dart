import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/models/task_model.dart';
import '../../domain/repositories/task_repository.dart';
import 'firestore_sync_helper.dart';

class FirestoreTaskRepository implements TaskRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreTaskRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('tasks');

  String get _currentUid => _auth.currentUser?.uid ?? '';

  Stream<List<TaskItem>> watchTasks({String? ownerUserId}) {
    Query<Map<String, dynamic>> query = _col.where('deleted', isEqualTo: false);
    if (ownerUserId != null) {
      query = query.where('ownerUserId', isEqualTo: ownerUserId);
    }

    return query.snapshots(includeMetadataChanges: true).asyncMap((snap) async {
      FirestoreSyncHelper.instance.updateFromMetadata(snap.metadata);
      final items = <TaskItem>[];

      for (final doc in snap.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = doc.id;
        final task = TaskItem.fromJson(data);

        // Check for offline concurrent edit conflict when remote sync settles
        if (!snap.metadata.hasPendingWrites && !snap.metadata.isFromCache) {
          final pending =
              await FirestoreSyncHelper.instance.getPendingEdit(task.id);
          if (pending != null) {
            if (task.updatedBy != _currentUid && !task.hasConflict) {
              final mineMap =
                  Map<String, dynamic>.from(pending['mine'] as Map);
              final conflict =
                  FirestoreSyncHelper.instance.buildConflictPayload(
                mine: mineMap,
                theirs: task.toJson(),
                candidateFields: const [
                  'title',
                  'description',
                  'time',
                  'date',
                  'isDone',
                  'reminderMinutes',
                  'goalId',
                ],
                mineUpdatedBy: _currentUid,
                theirsUpdatedBy: task.updatedBy,
              );
              if (conflict != null) {
                await doc.reference.update({'conflict': conflict});
                items.add(task.copyWith(conflict: conflict));
                await FirestoreSyncHelper.instance.clearPendingEdit(task.id);
                continue;
              }
            }
            await FirestoreSyncHelper.instance.clearPendingEdit(task.id);
          }
        }
        items.add(task);
      }

      return items;
    });
  }

  @override
  Future<List<TaskItem>> getTasks({
    String? date,
    String? goalId,
    String? ownerUserId,
  }) async {
    Query<Map<String, dynamic>> query = _col.where('deleted', isEqualTo: false);
    if (ownerUserId != null) {
      query = query.where('ownerUserId', isEqualTo: ownerUserId);
    }
    if (date != null) {
      query = query.where('date', isEqualTo: date);
    }
    if (goalId != null) {
      query = query.where('goalId', isEqualTo: goalId);
    }
    final snap = await query.get();
    return snap.docs.map((d) {
      final data = Map<String, dynamic>.from(d.data());
      data['id'] = d.id;
      return TaskItem.fromJson(data);
    }).toList();
  }

  @override
  Future<TaskItem?> getTaskById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    final data = Map<String, dynamic>.from(doc.data()!);
    data['id'] = doc.id;
    final task = TaskItem.fromJson(data);
    return task.deleted ? null : task;
  }

  @override
  Future<void> saveTask(TaskItem task) async {
    final ref = _col.doc(task.id);
    final now = DateTime.now();
    final existingSnap = await ref.get();

    if (existingSnap.exists && existingSnap.data() != null) {
      final remote = TaskItem.fromJson(
        Map<String, dynamic>.from(existingSnap.data()!)..['id'] = ref.id,
      );

      final baseVersion = task.version > 1 ? task.version - 1 : remote.version;
      // If remote version jumped ahead from another user, preserve both via conflict card
      if (remote.version > baseVersion &&
          remote.updatedBy != _currentUid &&
          _currentUid.isNotEmpty) {
        final conflict = FirestoreSyncHelper.instance.buildConflictPayload(
          mine: task.toJson(),
          theirs: remote.toJson(),
          candidateFields: const [
            'title',
            'description',
            'time',
            'date',
            'isDone',
            'reminderMinutes',
            'goalId',
          ],
          mineUpdatedBy: _currentUid,
          theirsUpdatedBy: remote.updatedBy,
        );
        if (conflict != null) {
          await ref.update({'conflict': conflict});
          return;
        }
      }

      await FirestoreSyncHelper.instance.recordPendingEdit(
        docId: task.id,
        baseVersion: remote.version,
        mineFields: task.toJson(),
        editorUid: _currentUid,
      );

      // Field-level update
      await ref.update({
        'title': task.title,
        'description': task.description,
        'time': task.time,
        'date': task.date,
        'iconKey': task.iconKey,
        'isDone': task.isDone,
        'isDue': task.isDue,
        'goalId': task.goalId,
        'goalTitle': task.goalTitle,
        'reminderMinutes': task.reminderMinutes,
        'updatedAt': now.toIso8601String(),
        'updatedBy': _currentUid.isNotEmpty ? _currentUid : task.updatedBy,
        'version': remote.version + 1,
        'schemaVersion': task.schemaVersion,
      });
    } else {
      final payload = task
          .copyWith(
            createdAt: now,
            updatedAt: now,
            updatedBy: _currentUid.isNotEmpty ? _currentUid : task.updatedBy,
            version: 1,
          )
          .toJson();
      await ref.set(payload);
    }
  }

  @override
  Future<void> deleteTask(String id) async {
    final ref = _col.doc(id);
    final snap = await ref.get();
    final currentVersion = (snap.data()?['version'] as int?) ?? 1;
    // Soft delete
    await ref.update({
      'deleted': true,
      'updatedAt': DateTime.now().toIso8601String(),
      'updatedBy': _currentUid,
      'version': currentVersion + 1,
    });
  }

  @override
  Future<void> toggleTaskDone(String id) async {
    final ref = _col.doc(id);
    final snap = await ref.get();
    if (!snap.exists || snap.data() == null) return;
    final data = snap.data()!;
    final currentDone = (data['isDone'] as bool?) ?? false;
    final currentDue = (data['isDue'] as bool?) ?? false;
    final currentVersion = (data['version'] as int?) ?? 1;
    final newDone = !currentDone;

    await FirestoreSyncHelper.instance.recordPendingEdit(
      docId: id,
      baseVersion: currentVersion,
      mineFields: {'isDone': newDone},
      editorUid: _currentUid,
    );

    await ref.update({
      'isDone': newDone,
      'isDue': newDone ? false : currentDue,
      'updatedAt': DateTime.now().toIso8601String(),
      'updatedBy': _currentUid,
      'version': currentVersion + 1,
    });
  }

  Future<void> resolveConflict(TaskItem task, {required bool keepMine}) async {
    final conflict = task.conflict;
    if (conflict == null) return;

    final chosen = Map<String, dynamic>.from(
      (keepMine ? conflict['mine'] : conflict['theirs']) as Map? ?? {},
    );
    await _col.doc(task.id).update({
      if (chosen.containsKey('title')) 'title': chosen['title'],
      if (chosen.containsKey('description'))
        'description': chosen['description'],
      if (chosen.containsKey('time')) 'time': chosen['time'],
      if (chosen.containsKey('date')) 'date': chosen['date'],
      if (chosen.containsKey('isDone')) 'isDone': chosen['isDone'],
      if (chosen.containsKey('reminderMinutes'))
        'reminderMinutes': chosen['reminderMinutes'],
      if (chosen.containsKey('goalId')) 'goalId': chosen['goalId'],
      if (chosen.containsKey('goalTitle')) 'goalTitle': chosen['goalTitle'],
      'conflict': null,
      'updatedAt': DateTime.now().toIso8601String(),
      'updatedBy': _currentUid,
      'version': task.version + 1,
    });
    await FirestoreSyncHelper.instance.clearPendingEdit(task.id);
  }
}
