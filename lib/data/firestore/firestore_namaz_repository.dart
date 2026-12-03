import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/app_users.dart';
import '../../domain/models/namaz_model.dart';
import '../../domain/repositories/namaz_repository.dart';
import 'firestore_sync_helper.dart';

class FirestoreNamazRepository implements NamazRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreNamazRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('namaz');

  String get _currentUid => _auth.currentUser?.uid ?? AppUsers.savairaUid;

  String _docId(String ownerUserId, String date) => '${ownerUserId}_$date';

  Stream<NamazRecord> watchRecordForDate(String date, {String? ownerUserId}) {
    final user = ownerUserId ?? _currentUid;
    final id = _docId(user, date);
    return _col.doc(id).snapshots(includeMetadataChanges: true).map((snap) {
      FirestoreSyncHelper.instance.updateFromMetadata(snap.metadata);
      if (!snap.exists || snap.data() == null) {
        return NamazRecord.defaultForDate(date, ownerUserId: user);
      }
      final data = Map<String, dynamic>.from(snap.data()!);
      data['id'] = snap.id;
      return NamazRecord.fromJson(data);
    });
  }

  @override
  Future<NamazRecord> getRecordForDate(String date, {String? ownerUserId}) async {
    final user = ownerUserId ?? _currentUid;
    final id = _docId(user, date);
    final snap = await _col.doc(id).get();
    if (!snap.exists || snap.data() == null) {
      final def = NamazRecord.defaultForDate(date, ownerUserId: user)
          .copyWith(id: id);
      if (user == _currentUid) {
        await _col.doc(id).set(def.toJson());
      }
      return def;
    }
    final data = Map<String, dynamic>.from(snap.data()!);
    data['id'] = snap.id;
    return NamazRecord.fromJson(data);
  }

  @override
  Future<void> saveRecord(NamazRecord record) async {
    final id = _docId(record.ownerUserId, record.date);
    final ref = _col.doc(id);
    final snap = await ref.get();
    final now = DateTime.now();

    if (snap.exists && snap.data() != null) {
      final currentVersion = (snap.data()!['version'] as int?) ?? 1;
      await ref.update({
        'fajr': record.fajr.toJson(),
        'zuhar': record.zuhar.toJson(),
        'asar': record.asar.toJson(),
        'maghrib': record.maghrib.toJson(),
        'isha': record.isha.toJson(),
        'updatedAt': now.toIso8601String(),
        'updatedBy': _currentUid,
        'version': currentVersion + 1,
      });
    } else {
      await ref.set(record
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

  String _normalizeKey(String prayerKey) {
    switch (prayerKey.toLowerCase()) {
      case 'dhuhr':
        return 'zuhar';
      case 'asr':
        return 'asar';
      default:
        return prayerKey.toLowerCase();
    }
  }

  @override
  Future<void> updatePrayerStatus(
    String date,
    String prayerKey,
    String status, {
    String? ownerUserId,
  }) async {
    final user = ownerUserId ?? _currentUid;
    final id = _docId(user, date);
    final ref = _col.doc(id);
    final snap = await ref.get();
    final field = _normalizeKey(prayerKey);
    final now = DateTime.now().toIso8601String();

    if (!snap.exists) {
      await getRecordForDate(date, ownerUserId: user);
      final createdSnap = await ref.get();
      final currentVersion = (createdSnap.data()?['version'] as int?) ?? 1;
      await ref.update({
        '$field.status': status,
        '$field.isDone': status == 'completed',
        'updatedAt': now,
        'updatedBy': _currentUid,
        'version': currentVersion + 1,
      });
      return;
    }

    final currentVersion = (snap.data()?['version'] as int?) ?? 1;
    // Field-level nested update
    await ref.update({
      '$field.status': status,
      '$field.isDone': status == 'completed',
      'updatedAt': now,
      'updatedBy': _currentUid,
      'version': currentVersion + 1,
    });
  }

  @override
  Future<void> updatePrayerTime(
    String date,
    String prayerKey,
    String newTime, {
    String? ownerUserId,
  }) async {
    final user = ownerUserId ?? _currentUid;
    final id = _docId(user, date);
    final ref = _col.doc(id);
    final snap = await ref.get();
    final field = _normalizeKey(prayerKey);
    final now = DateTime.now().toIso8601String();

    if (!snap.exists) {
      await getRecordForDate(date, ownerUserId: user);
      final createdSnap = await ref.get();
      final currentVersion = (createdSnap.data()?['version'] as int?) ?? 1;
      await ref.update({
        '$field.status': status,
        '$field.isDone': status == 'completed',
        'updatedAt': now,
        'updatedBy': _currentUid,
        'version': currentVersion + 1,
      });
      return;
    }

    final currentVersion = (snap.data()?['version'] as int?) ?? 1;
    // Field-level nested update
    await ref.update({
      '$field.time': newTime,
      'updatedAt': now,
      'updatedBy': _currentUid,
      'version': currentVersion + 1,
    });
  }
}
