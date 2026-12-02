import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/app_users.dart';
import '../../domain/models/user_settings_model.dart';
import '../../domain/repositories/settings_repository.dart';
import 'firestore_sync_helper.dart';

class FirestoreSettingsRepository implements SettingsRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreSettingsRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('settings');

  String get _currentUid => _auth.currentUser?.uid ?? AppUsers.savairaUid;

  UserSettings _defaultFor(String uid) {
    final now = DateTime.now();
    return UserSettings(
      id: uid,
      ownerUserId: uid,
      createdAt: now,
      updatedAt: now,
      updatedBy: uid,
    );
  }

  Stream<UserSettings> watchSettings(String userId) {
    return _col
        .doc(userId)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      FirestoreSyncHelper.instance.updateFromMetadata(snap.metadata);
      if (!snap.exists || snap.data() == null) {
        return _defaultFor(userId);
      }
      final data = Map<String, dynamic>.from(snap.data()!);
      data['id'] = snap.id;
      return UserSettings.fromJson(data);
    });
  }

  @override
  Future<UserSettings> getSettings({String? userId}) async {
    final uid = userId ?? _currentUid;
    final snap = await _col.doc(uid).get();
    if (!snap.exists || snap.data() == null) {
      final def = _defaultFor(uid);
      if (uid == _currentUid) {
        await _col.doc(uid).set(def.toJson());
      }
      return def;
    }
    final data = Map<String, dynamic>.from(snap.data()!);
    data['id'] = snap.id;
    return UserSettings.fromJson(data);
  }

  @override
  Future<void> saveSettings(UserSettings settings) async {
    final uid = settings.ownerUserId;
    final ref = _col.doc(uid);
    final snap = await ref.get();
    final now = DateTime.now();

    if (snap.exists && snap.data() != null) {
      final currentVersion = (snap.data()!['version'] as int?) ?? 1;
      await ref.update({
        'notificationsEnabled': settings.notificationsEnabled,
        'soundEnabled': settings.soundEnabled,
        'vibrationEnabled': settings.vibrationEnabled,
        'silentMode': settings.silentMode,
        'morningSummaryTime': settings.morningSummaryTime,
        'nightReminderTime': settings.nightReminderTime,
        'defaultReminderOffset': settings.defaultReminderOffset,
        'customRingtone': settings.customRingtone,
        'updatedAt': now.toIso8601String(),
        'updatedBy': _currentUid,
        'version': currentVersion + 1,
      });
    } else {
      await ref.set(settings
          .copyWith(
            id: uid,
            createdAt: now,
            updatedAt: now,
            updatedBy: _currentUid,
            version: 1,
          )
          .toJson());
    }
  }
}
