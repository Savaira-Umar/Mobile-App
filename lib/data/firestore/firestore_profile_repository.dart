import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/app_users.dart';
import '../../domain/models/user_profile_model.dart';
import '../../domain/repositories/profile_repository.dart';
import 'firestore_sync_helper.dart';

class FirestoreProfileRepository implements ProfileRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreProfileRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('profiles');

  String get _currentUid => _auth.currentUser?.uid ?? AppUsers.savairaUid;

  String _generateSalt([int length = 16]) {
    final random = Random.secure();
    final values = List<int>.generate(length, (i) => random.nextInt(256));
    return values.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  String _hashWithSalt(String input, String salt) {
    final bytes = utf8.encode('$salt:$input');
    return sha256.convert(bytes).toString();
  }

  UserProfile _defaultProfileFor(String uid) {
    final now = DateTime.now();
    final currentUser = _auth.currentUser;
    final email = (currentUser != null && currentUser.uid == uid)
        ? (currentUser.email ?? '')
        : '';
    return UserProfile(
      id: uid,
      userId: uid,
      displayName: AppUsers.defaultDisplayName(uid),
      email: email,
      ownerUserId: uid,
      createdAt: now,
      updatedAt: now,
      updatedBy: uid,
    );
  }

  Stream<UserProfile> watchProfile(String userId) {
    return _col
        .doc(userId)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      FirestoreSyncHelper.instance.updateFromMetadata(snap.metadata);
      if (!snap.exists || snap.data() == null) {
        return _defaultProfileFor(userId);
      }
      final data = Map<String, dynamic>.from(snap.data()!);
      data['id'] = snap.id;
      return UserProfile.fromJson(data);
    });
  }

  @override
  Future<UserProfile> getProfile({String? userId}) async {
    final uid = userId ?? _currentUid;
    final doc = await _col.doc(uid).get();
    if (!doc.exists || doc.data() == null) {
      final def = _defaultProfileFor(uid);
      if (uid == _currentUid) {
        await _col.doc(uid).set(def.toJson());
      }
      return def;
    }
    final data = Map<String, dynamic>.from(doc.data()!);
    data['id'] = doc.id;
    return UserProfile.fromJson(data);
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    final uid = profile.userId;
    final ref = _col.doc(uid);
    final snap = await ref.get();
    final now = DateTime.now();

    if (snap.exists && snap.data() != null) {
      final currentVersion = (snap.data()!['version'] as int?) ?? 1;
      await ref.update({
        'displayName': profile.displayName,
        'email': profile.email,
        'avatarBase64': profile.avatarBase64,
        'user2Salt': profile.user2Salt,
        'user2NameHash': profile.user2NameHash,
        'user2PinHash': profile.user2PinHash,
        'isUser2Configured': profile.isUser2Configured,
        'updatedAt': now.toIso8601String(),
        'updatedBy': _currentUid,
        'version': currentVersion + 1,
      });
    } else {
      await ref.set(profile
          .copyWith(
            id: uid,
            ownerUserId: uid,
            createdAt: now,
            updatedAt: now,
            updatedBy: _currentUid,
            version: 1,
          )
          .toJson());
    }
  }

  @override
  Future<void> setupUser2(
    String name,
    String pin, {
    String? ownerUserId,
  }) async {
    final uid = ownerUserId ?? _currentUid;
    final profile = await getProfile(userId: uid);
    final salt = _generateSalt();
    final nameHash = _hashWithSalt(name.trim().toLowerCase(), salt);
    final pinHash = _hashWithSalt(pin.trim(), salt);

    await saveProfile(
      profile.copyWith(
        user2Salt: salt,
        user2NameHash: nameHash,
        user2PinHash: pinHash,
        isUser2Configured: true,
      ),
    );
  }

  @override
  Future<bool> verifyUser2Credentials(
    String name,
    String pin, {
    String? ownerUserId,
  }) async {
    final uid = ownerUserId ?? _currentUid;
    final profile = await getProfile(userId: uid);
    if (!profile.isUser2Configured ||
        profile.user2Salt == null ||
        profile.user2NameHash == null ||
        profile.user2PinHash == null) {
      return false;
    }

    final salt = profile.user2Salt!;
    return _hashWithSalt(name.trim().toLowerCase(), salt) ==
            profile.user2NameHash &&
        _hashWithSalt(pin.trim(), salt) == profile.user2PinHash;
  }

  @override
  Future<void> saveAvatar(String imagePath, {String userId = ''}) async {
    final uid = userId.isEmpty ? _currentUid : userId;
    final file = File(imagePath);
    if (!await file.exists()) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 150 * 1024) {
      throw Exception('Image exceeds 150 KB limit.');
    }
    await saveAvatarBase64(base64Encode(bytes), userId: uid);
  }

  @override
  Future<void> saveAvatarBase64(String base64Data,
      {required String userId}) async {
    final ref = _col.doc(userId);
    final snap = await ref.get();
    final now = DateTime.now().toIso8601String();
    if (!snap.exists) {
      await getProfile(userId: userId);
    }
    final currentVersion = (snap.data()?['version'] as int?) ?? 1;
    await ref.update({
      'avatarBase64': base64Data,
      'updatedAt': now,
      'updatedBy': _currentUid,
      'version': currentVersion + 1,
    });
  }
}
