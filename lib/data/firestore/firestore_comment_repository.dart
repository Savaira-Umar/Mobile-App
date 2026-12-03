import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/models/comment_model.dart';
import '../../domain/repositories/comment_repository.dart';
import 'firestore_sync_helper.dart';

class FirestoreCommentRepository implements CommentRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreCommentRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('comments');

  String get _currentUid => _auth.currentUser?.uid ?? '';

  Stream<List<CommentItem>> watchComments(String taskId) {
    return _col
        .where('taskId', isEqualTo: taskId)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      FirestoreSyncHelper.instance.updateFromMetadata(snap.metadata);
      final list = snap.docs
          .map((d) {
            final data = Map<String, dynamic>.from(d.data());
            data['id'] = d.id;
            return CommentItem.fromJson(data);
          })
          .where((c) => !c.deleted)
          .toList();
      list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return list;
    });
  }

  @override
  Future<List<CommentItem>> getComments(String taskId) async {
    final snap = await _col.where('taskId', isEqualTo: taskId).get();
    final list = snap.docs
        .map((d) {
          final data = Map<String, dynamic>.from(d.data());
          data['id'] = d.id;
          return CommentItem.fromJson(data);
        })
        .where((c) => !c.deleted)
        .toList();
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  @override
  Future<void> addComment(CommentItem comment) async {
    final ref = _col.doc(comment.id);
    final now = DateTime.now();
    await ref.set(comment
        .copyWith(
          createdAt: now,
          updatedAt: now,
          updatedBy: _currentUid,
          version: 1,
        )
        .toJson());
    // Note: Keep task commentCount updated if the current user owns the task;
    // partner comments increment via live stream or owner side without violating strict task rules!
    try {
      final taskRef = _firestore.collection('tasks').doc(comment.taskId);
      final taskSnap = await taskRef.get();
      if (taskSnap.exists && taskSnap.data()?['ownerUserId'] == _currentUid) {
        await taskRef.update({'commentCount': FieldValue.increment(1)});
      }
    } catch (_) {}
  }

  @override
  Future<void> deleteComment(String commentId) async {
    final ref = _col.doc(commentId);
    final snap = await ref.get();
    final data = snap.data();
    final taskId = data?['taskId'] as String?;
    final currentVersion = (data?['version'] as int?) ?? 1;

    await ref.update({
      'deleted': true,
      'updatedAt': DateTime.now().toIso8601String(),
      'updatedBy': _currentUid,
      'version': currentVersion + 1,
    });

    if (taskId != null) {
      try {
        final taskRef = _firestore.collection('tasks').doc(taskId);
        final taskSnap = await taskRef.get();
        if (taskSnap.exists && taskSnap.data()?['ownerUserId'] == _currentUid) {
          await taskRef.update({'commentCount': FieldValue.increment(-1)});
        }
      } catch (_) {}
    }
  }

  @override
  Future<void> updateComment(CommentItem comment) async {
    final ref = _col.doc(comment.id);
    final snap = await ref.get();
    final currentVersion = (snap.data()?['version'] as int?) ?? 1;

    await ref.update({
      'text': comment.text,
      'updatedAt': DateTime.now().toIso8601String(),
      'updatedBy': _currentUid,
      'version': currentVersion + 1,
    });
  }
}
