import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/app_users.dart';
import '../../domain/models/night_review_model.dart';
import '../../domain/repositories/night_review_repository.dart';
import 'firestore_sync_helper.dart';

class FirestoreNightReviewRepository implements NightReviewRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreNightReviewRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('reviews');

  String get _currentUid => _auth.currentUser?.uid ?? AppUsers.savairaUid;

  String _docId(String ownerUserId, String date) => '${ownerUserId}_$date';

  Stream<NightReview?> watchReviewForDate(String date, {String? ownerUserId}) {
    final user = ownerUserId ?? _currentUid;
    final id = _docId(user, date);
    return _col.doc(id).snapshots(includeMetadataChanges: true).map((snap) {
      FirestoreSyncHelper.instance.updateFromMetadata(snap.metadata);
      if (!snap.exists || snap.data() == null) return null;
      final data = Map<String, dynamic>.from(snap.data()!);
      data['id'] = snap.id;
      final review = NightReview.fromJson(data);
      return review.deleted ? null : review;
    });
  }

  @override
  Future<NightReview?> getReviewForDate(String date,
      {String? ownerUserId}) async {
    final user = ownerUserId ?? _currentUid;
    final snap = await _col.doc(_docId(user, date)).get();
    if (!snap.exists || snap.data() == null) return null;
    final data = Map<String, dynamic>.from(snap.data()!);
    data['id'] = snap.id;
    final review = NightReview.fromJson(data);
    return review.deleted ? null : review;
  }

  @override
  Future<void> saveReview(NightReview review) async {
    final id = _docId(review.ownerUserId, review.date);
    final ref = _col.doc(id);
    final snap = await ref.get();
    final now = DateTime.now();

    if (snap.exists && snap.data() != null) {
      final currentVersion = (snap.data()!['version'] as int?) ?? 1;
      await ref.update({
        'completedTasks': review.completedTasks,
        'pendingTasks': review.pendingTasks,
        'reflections': review.reflections,
        'tomorrowPlan': review.tomorrowPlan,
        'updatedAt': now.toIso8601String(),
        'updatedBy': _currentUid,
        'version': currentVersion + 1,
      });
    } else {
      await ref.set(review
          .copyWith(
            id: id,
            createdAt: now,
            updatedAt: now,
            updatedBy: _currentUid,
            version: 1,
          )
          .toJson());
    }
  }
}
