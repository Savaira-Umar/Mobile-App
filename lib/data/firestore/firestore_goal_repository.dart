import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/models/goal_model.dart';
import '../../domain/repositories/goal_repository.dart';
import 'firestore_sync_helper.dart';

class FirestoreGoalRepository implements GoalRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreGoalRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('goals');

  String get _currentUid => _auth.currentUser?.uid ?? '';

  Stream<List<GoalItem>> watchGoals({String? ownerUserId}) {
    Query<Map<String, dynamic>> query = _col.where('deleted', isEqualTo: false);
    if (ownerUserId != null) {
      query = query.where('ownerUserId', isEqualTo: ownerUserId);
    }

    return query.snapshots(includeMetadataChanges: true).asyncMap((snap) async {
      FirestoreSyncHelper.instance.updateFromMetadata(snap.metadata);
      final goals = <GoalItem>[];

      for (final doc in snap.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = doc.id;
        final goal = GoalItem.fromJson(data);

        if (!snap.metadata.hasPendingWrites && !snap.metadata.isFromCache) {
          final pending =
              await FirestoreSyncHelper.instance.getPendingEdit(goal.id);
          if (pending != null) {
            if (goal.updatedBy != _currentUid && !goal.hasConflict) {
              final mineMap =
                  Map<String, dynamic>.from(pending['mine'] as Map);
              final conflict =
                  FirestoreSyncHelper.instance.buildConflictPayload(
                mine: mineMap,
                theirs: goal.toJson(),
                candidateFields: const [
                  'title',
                  'description',
                  'targetDate',
                  'iconKey',
                ],
                mineUpdatedBy: _currentUid,
                theirsUpdatedBy: goal.updatedBy,
              );
              if (conflict != null) {
                await doc.reference.update({'conflict': conflict});
                goals.add(goal.copyWith(conflict: conflict));
                await FirestoreSyncHelper.instance.clearPendingEdit(goal.id);
                continue;
              }
            }
            await FirestoreSyncHelper.instance.clearPendingEdit(goal.id);
          }
        }
        goals.add(goal);
      }

      return goals;
    });
  }

  @override
  Future<List<GoalItem>> getGoals({String? ownerUserId}) async {
    Query<Map<String, dynamic>> query = _col.where('deleted', isEqualTo: false);
    if (ownerUserId != null) {
      query = query.where('ownerUserId', isEqualTo: ownerUserId);
    }
    final snap = await query.get();
    return snap.docs.map((d) {
      final data = Map<String, dynamic>.from(d.data());
      data['id'] = d.id;
      return GoalItem.fromJson(data);
    }).toList();
  }

  @override
  Future<GoalItem?> getGoalById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    final data = Map<String, dynamic>.from(doc.data()!);
    data['id'] = doc.id;
    final goal = GoalItem.fromJson(data);
    return goal.deleted ? null : goal;
  }

  @override
  Future<void> saveGoal(GoalItem goal) async {
    final ref = _col.doc(goal.id);
    final now = DateTime.now();
    final existingSnap = await ref.get();

    if (existingSnap.exists && existingSnap.data() != null) {
      final remote = GoalItem.fromJson(
        Map<String, dynamic>.from(existingSnap.data()!)..['id'] = ref.id,
      );

      await FirestoreSyncHelper.instance.recordPendingEdit(
        docId: goal.id,
        baseVersion: remote.version,
        mineFields: goal.toJson(),
        editorUid: _currentUid,
      );

      await ref.update({
        'title': goal.title,
        'description': goal.description,
        'targetDate': goal.targetDate,
        'iconKey': goal.iconKey,
        'updatedAt': now.toIso8601String(),
        'updatedBy': _currentUid.isNotEmpty ? _currentUid : goal.updatedBy,
        'version': remote.version + 1,
        'schemaVersion': goal.schemaVersion,
      });
    } else {
      await ref.set(goal
          .copyWith(
            createdAt: now,
            updatedAt: now,
            updatedBy: _currentUid.isNotEmpty ? _currentUid : goal.updatedBy,
            version: 1,
          )
          .toJson());
    }
  }

  @override
  Future<void> deleteGoal(String id) async {
    final ref = _col.doc(id);
    final snap = await ref.get();
    final currentVersion = (snap.data()?['version'] as int?) ?? 1;
    await ref.update({
      'deleted': true,
      'updatedAt': DateTime.now().toIso8601String(),
      'updatedBy': _currentUid,
      'version': currentVersion + 1,
    });
  }

  @override
  Future<void> recalculateGoalProgress(String goalId) async {
    final goalRef = _col.doc(goalId);
    final goalSnap = await goalRef.get();
    if (!goalSnap.exists || goalSnap.data() == null) return;

    final tasksSnap = await _firestore
        .collection('tasks')
        .where('goalId', isEqualTo: goalId)
        .where('deleted', isEqualTo: false)
        .get();

    final total = tasksSnap.docs.length;
    final completed =
        tasksSnap.docs.where((d) => (d.data()['isDone'] as bool?) ?? false).length;

    await goalRef.update({
      'completedTasks': completed,
      'totalTasks': total,
      'updatedAt': DateTime.now().toIso8601String(),
      'updatedBy': _currentUid,
    });
  }

  Future<void> resolveConflict(GoalItem goal, {required bool keepMine}) async {
    final conflict = goal.conflict;
    if (conflict == null) return;

    final chosen = Map<String, dynamic>.from(
      (keepMine ? conflict['mine'] : conflict['theirs']) as Map? ?? {},
    );
    await _col.doc(goal.id).update({
      if (chosen.containsKey('title')) 'title': chosen['title'],
      if (chosen.containsKey('description'))
        'description': chosen['description'],
      if (chosen.containsKey('targetDate')) 'targetDate': chosen['targetDate'],
      if (chosen.containsKey('iconKey')) 'iconKey': chosen['iconKey'],
      'conflict': null,
      'updatedAt': DateTime.now().toIso8601String(),
      'updatedBy': _currentUid,
      'version': goal.version + 1,
    });
    await FirestoreSyncHelper.instance.clearPendingEdit(goal.id);
  }
}
