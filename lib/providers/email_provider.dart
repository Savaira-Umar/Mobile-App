import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/models/email_model.dart';
import 'app_providers.dart';

/// Streams the active user's private emails from Firestore (`email_items`).
/// Strictly scoped by `ownerUserId` so partner cannot access them.
final emailItemsProvider =
    StreamProvider.family<List<EmailItem>, String>((ref, ownerUserId) {
  if (!ref.watch(useFirebaseProvider)) {
    return Stream.value(const <EmailItem>[]);
  }
  return FirebaseFirestore.instance
      .collection('email_items')
      .where('ownerUserId', isEqualTo: ownerUserId)
      .snapshots()
      .map((snap) {
    final items = snap.docs
        .map((doc) {
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] = doc.id;
          return EmailItem.fromJson(data);
        })
        .where((e) => !e.isTrashed)
        .toList();
    items.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
    return items;
  });
});

/// Streams the active user's Email Assistant settings & AI instructions.
final emailSettingsProvider =
    StreamProvider.family<EmailAssistantSettings, String>((ref, ownerUserId) {
  final defaults = EmailAssistantSettings.defaults(ownerUserId: ownerUserId);
  if (!ref.watch(useFirebaseProvider)) {
    return Stream.value(defaults);
  }
  return FirebaseFirestore.instance
      .collection('email_settings')
      .doc(ownerUserId)
      .snapshots()
      .map((doc) {
    if (!doc.exists || doc.data() == null) return defaults;
    return EmailAssistantSettings.fromJson(
      Map<String, dynamic>.from(doc.data()!),
      fallbackUid: ownerUserId,
    );
  });
});

class EmailAssistantActions {
  final Ref _ref;
  EmailAssistantActions(this._ref);

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Future<void> toggleRead(EmailItem email) async {
    if (!_ref.read(useFirebaseProvider)) return;
    await _db.collection('email_items').doc(email.id).update({
      'isRead': !email.isRead,
    });
  }

  Future<void> toggleSaved(EmailItem email) async {
    if (!_ref.read(useFirebaseProvider)) return;
    await _db.collection('email_items').doc(email.id).update({
      'isSaved': !email.isSaved,
    });
  }

  Future<void> toggleImportant(EmailItem email) async {
    if (!_ref.read(useFirebaseProvider)) return;
    await _db.collection('email_items').doc(email.id).update({
      'isImportant': !email.isImportant,
    });
  }

  Future<void> overrideCategory(EmailItem email, EmailCategory category) async {
    if (!_ref.read(useFirebaseProvider)) return;
    await _db.collection('email_items').doc(email.id).update({
      'category': category.name,
      'isManuallyCategorized': true,
    });
  }

  Future<void> saveSettings(EmailAssistantSettings settings) async {
    if (!_ref.read(useFirebaseProvider)) return;
    await _db
        .collection('email_settings')
        .doc(settings.ownerUserId)
        .set(settings.toJson(), SetOptions(merge: true));
  }

  /// Moves confirmed emails to Gmail Trash (via Cloudflare Worker if configured)
  /// and marks them trashed in Firestore. Never permanently hard-deletes.
  Future<String> trashEmails({
    required List<EmailItem> emails,
    required EmailAssistantSettings settings,
  }) async {
    if (emails.isEmpty) return 'No emails selected.';

    final workerUrl = settings.backendWorkerUrl?.trim() ?? '';
    String backendStatus = 'Moved in Ourday (connect backend to sync Gmail Trash)';

    if (workerUrl.isNotEmpty) {
      try {
        final uri = Uri.parse('${workerUrl.replaceAll(RegExp(r'/$'), '')}/trash');
        final res = await _postJson(uri, {
          'ownerUserId': settings.ownerUserId,
          'messageIds': emails.map((e) => e.gmailMessageId).toList(),
        });
        if (res >= 200 && res < 300) {
          backendStatus =
              'Moved ${emails.length} email${emails.length > 1 ? 's' : ''} to Gmail Trash (30-day recoverable).';
        }
      } catch (_) {
        backendStatus = 'Backend unreachable — marked trashed locally only.';
      }
    }

    if (_ref.read(useFirebaseProvider)) {
      final batch = _db.batch();
      for (final e in emails) {
        batch.update(_db.collection('email_items').doc(e.id), {'isTrashed': true});
      }
      await batch.commit();
    }
    return backendStatus;
  }

  /// Requests safe unsubscribe via Cloudflare Worker (RFC 8058 one-click when supported).
  Future<String> unsubscribeFromEmail({
    required EmailItem email,
    required EmailAssistantSettings settings,
  }) async {
    if (!email.canUnsubscribe) {
      return 'No unsubscribe header found for this sender.';
    }
    final workerUrl = settings.backendWorkerUrl?.trim() ?? '';
    if (workerUrl.isEmpty) {
      return 'Backend not configured yet. Unsubscribe link: ${email.unsubscribeUrl}';
    }
    final uri =
        Uri.parse('${workerUrl.replaceAll(RegExp(r'/$'), '')}/unsubscribe');
    final status = await _postJson(uri, {
      'ownerUserId': settings.ownerUserId,
      'messageId': email.gmailMessageId,
      'unsubscribeUrl': email.unsubscribeUrl,
      'oneClick': email.supportsOneClickUnsubscribe,
    });
    if (status >= 200 && status < 300) {
      return 'Unsubscribe request sent to ${email.senderName}.';
    }
    return 'Could not auto-unsubscribe. Please open link manually.';
  }

  Future<int> _postJson(Uri uri, Map<String, dynamic> body) async {
    final client = HttpClient();
    try {
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(body));
      final res = await req.close();
      await res.drain<void>();
      return res.statusCode;
    } finally {
      client.close();
    }
  }
}

final emailAssistantActionsProvider = Provider<EmailAssistantActions>((ref) {
  return EmailAssistantActions(ref);
});
