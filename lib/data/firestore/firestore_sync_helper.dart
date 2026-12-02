import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../core/widgets/sync_badge.dart';
import '../local/local_json_storage.dart';

/// Shared Firestore sync tracker & offline conflict detector.
class FirestoreSyncHelper {
  FirestoreSyncHelper._();
  static final FirestoreSyncHelper instance = FirestoreSyncHelper._();

  final ValueNotifier<SyncStatus> statusNotifier =
      ValueNotifier<SyncStatus>(SyncStatus.synced);

  static const String _pendingFile = 'pending_offline_edits.json';
  Map<String, Map<String, dynamic>>? _pendingEdits;

  void updateFromMetadata(SnapshotMetadata metadata) {
    final SyncStatus next;
    if (metadata.hasPendingWrites) {
      next = SyncStatus.syncing;
    } else if (metadata.isFromCache) {
      next = SyncStatus.offline;
    } else {
      next = SyncStatus.synced;
    }
    if (statusNotifier.value != next) {
      statusNotifier.value = next;
    }
  }

  Future<Map<String, Map<String, dynamic>>> _loadPending() async {
    if (_pendingEdits != null) return _pendingEdits!;
    final raw = await LocalJsonStorage.readJson(_pendingFile);
    _pendingEdits = {};
    if (raw is Map) {
      for (final entry in raw.entries) {
        if (entry.value is Map) {
          _pendingEdits![entry.key.toString()] =
              Map<String, dynamic>.from(entry.value as Map);
        }
      }
    }
    return _pendingEdits!;
  }

  Future<void> _persistPending() async {
    if (_pendingEdits == null) return;
    await LocalJsonStorage.writeJson(_pendingFile, _pendingEdits);
  }

  Future<void> recordPendingEdit({
    required String docId,
    required int baseVersion,
    required Map<String, dynamic> mineFields,
    required String editorUid,
  }) async {
    final pending = await _loadPending();
    pending[docId] = {
      'baseVersion': baseVersion,
      'editedFields': mineFields.keys.toList(),
      'mine': mineFields,
      'updatedBy': editorUid,
      'editedAt': DateTime.now().toIso8601String(),
    };
    await _persistPending();
  }

  Future<void> clearPendingEdit(String docId) async {
    final pending = await _loadPending();
    if (pending.remove(docId) != null) {
      await _persistPending();
    }
  }

  Future<Map<String, dynamic>?> getPendingEdit(String docId) async {
    final pending = await _loadPending();
    return pending[docId];
  }

  /// Builds a conflict payload if overlapping fields were modified concurrently.
  Map<String, dynamic>? buildConflictPayload({
    required Map<String, dynamic> mine,
    required Map<String, dynamic> theirs,
    required List<String> candidateFields,
    required String mineUpdatedBy,
    required String theirsUpdatedBy,
  }) {
    final overlapping = <String>[];
    for (final field in candidateFields) {
      if (mine.containsKey(field) &&
          theirs.containsKey(field) &&
          mine[field].toString() != theirs[field].toString()) {
        overlapping.add(field);
      }
    }
    if (overlapping.isEmpty) return null;

    return {
      'mine': mine,
      'theirs': theirs,
      'fields': overlapping,
      'mineUpdatedBy': mineUpdatedBy,
      'theirsUpdatedBy': theirsUpdatedBy,
      'detectedAt': DateTime.now().toIso8601String(),
    };
  }
}
