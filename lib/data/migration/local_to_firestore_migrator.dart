import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_users.dart';
import '../local/local_json_storage.dart';

/// One-time migration: uploads any existing Phase-2 local JSON data to Firestore
/// for the logged-in user so nothing created offline/locally is lost.
class LocalToFirestoreMigrator {
  static const String _prefPrefix = 'ourday_migrated_v1_';

  static Future<void> runIfNeeded(String uid) async {
    if (!AppUsers.isAllowedUid(uid)) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_prefPrefix$uid';
      if (prefs.getBool(key) == true) return;

      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();
      int ops = 0;

      // 1. Migrate tasks belonging to this user
      final tasksRaw = await LocalJsonStorage.readJson('tasks.json');
      if (tasksRaw is List) {
        for (final item in tasksRaw) {
          if (item is! Map) continue;
          final map = Map<String, dynamic>.from(item);
          final mappedOwner =
              AppUsers.normalizeUid((map['ownerUserId'] as String?) ?? '');
          if (mappedOwner == uid) {
            final docId = map['id']?.toString();
            if (docId != null && docId.isNotEmpty) {
              map['ownerUserId'] = uid;
              map['updatedBy'] = uid;
              batch.set(
                firestore.collection('tasks').doc(docId),
                map,
                SetOptions(merge: true),
              );
              ops++;
            }
          }
        }
      }

      // 2. Migrate goals belonging to this user
      final goalsRaw = await LocalJsonStorage.readJson('goals.json');
      if (goalsRaw is List) {
        for (final item in goalsRaw) {
          if (item is! Map) continue;
          final map = Map<String, dynamic>.from(item);
          final mappedOwner =
              AppUsers.normalizeUid((map['ownerUserId'] as String?) ?? '');
          if (mappedOwner == uid) {
            final docId = map['id']?.toString();
            if (docId != null && docId.isNotEmpty) {
              map['ownerUserId'] = uid;
              map['updatedBy'] = uid;
              batch.set(
                firestore.collection('goals').doc(docId),
                map,
                SetOptions(merge: true),
              );
              ops++;
            }
          }
        }
      }

      // 3. Migrate Namaz records belonging to this user
      final namazRaw = await LocalJsonStorage.readJson('namaz.json');
      if (namazRaw is List) {
        for (final item in namazRaw) {
          if (item is! Map) continue;
          final map = Map<String, dynamic>.from(item);
          final mappedOwner =
              AppUsers.normalizeUid((map['ownerUserId'] as String?) ?? '');
          final date = map['date']?.toString();
          if (mappedOwner == uid && date != null && date.isNotEmpty) {
            final docId = '${uid}_$date';
            map['id'] = docId;
            map['ownerUserId'] = uid;
            map['updatedBy'] = uid;
            batch.set(
              firestore.collection('namaz').doc(docId),
              map,
              SetOptions(merge: true),
            );
            ops++;
          }
        }
      }

      // 4. Migrate Night Reviews belonging to this user
      final reviewsRaw = await LocalJsonStorage.readJson('reviews.json');
      if (reviewsRaw is List) {
        for (final item in reviewsRaw) {
          if (item is! Map) continue;
          final map = Map<String, dynamic>.from(item);
          final mappedOwner =
              AppUsers.normalizeUid((map['ownerUserId'] as String?) ?? '');
          final date = map['date']?.toString();
          if (mappedOwner == uid && date != null && date.isNotEmpty) {
            final docId = '${uid}_$date';
            map['id'] = docId;
            map['ownerUserId'] = uid;
            map['updatedBy'] = uid;
            batch.set(
              firestore.collection('reviews').doc(docId),
              map,
              SetOptions(merge: true),
            );
            ops++;
          }
        }
      }

      // 5. Migrate comments authored by this user
      final commentsRaw = await LocalJsonStorage.readJson('comments.json');
      if (commentsRaw is List) {
        for (final item in commentsRaw) {
          if (item is! Map) continue;
          final map = Map<String, dynamic>.from(item);
          final mappedAuthor =
              AppUsers.normalizeUid((map['authorUserId'] as String?) ?? '');
          if (mappedAuthor == uid) {
            final docId = map['id']?.toString();
            if (docId != null && docId.isNotEmpty) {
              map['authorUserId'] = uid;
              map['ownerUserId'] = AppUsers.normalizeUid(
                  (map['ownerUserId'] as String?) ?? uid);
              map['updatedBy'] = uid;
              batch.set(
                firestore.collection('comments').doc(docId),
                map,
                SetOptions(merge: true),
              );
              ops++;
            }
          }
        }
      }

      // 6. Migrate user's profile & settings
      final profilesRaw = await LocalJsonStorage.readJson('profiles.json');
      if (profilesRaw is List) {
        for (final item in profilesRaw) {
          if (item is! Map) continue;
          final map = Map<String, dynamic>.from(item);
          final mappedUser =
              AppUsers.normalizeUid((map['userId'] as String?) ?? '');
          if (mappedUser == uid) {
            map['id'] = uid;
            map['userId'] = uid;
            map['ownerUserId'] = uid;
            map['updatedBy'] = uid;
            batch.set(
              firestore.collection('profiles').doc(uid),
              map,
              SetOptions(merge: true),
            );
            ops++;
          }
        }
      }

      final settingsRaw = await LocalJsonStorage.readJson('settings.json');
      if (settingsRaw is List) {
        for (final item in settingsRaw) {
          if (item is! Map) continue;
          final map = Map<String, dynamic>.from(item);
          final mappedOwner =
              AppUsers.normalizeUid((map['ownerUserId'] as String?) ?? '');
          if (mappedOwner == uid) {
            map['id'] = uid;
            map['ownerUserId'] = uid;
            map['updatedBy'] = uid;
            batch.set(
              firestore.collection('settings').doc(uid),
              map,
              SetOptions(merge: true),
            );
            ops++;
          }
        }
      }

      if (ops > 0) {
        await batch.commit().timeout(const Duration(seconds: 8));
      }
      await prefs.setBool(key, true);
    } catch (e) {
      debugPrint('LocalToFirestoreMigrator skipped: $e');
    }
  }
}
