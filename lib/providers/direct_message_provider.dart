import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/models/direct_message_model.dart';
import 'app_providers.dart';

final directMessagesProvider = StreamProvider<List<DirectMessage>>((ref) {
  final useFirebase = ref.watch(useFirebaseProvider);
  if (!useFirebase) {
    return Stream.value(const <DirectMessage>[]);
  }
  return FirebaseFirestore.instance
      .collection('direct_messages')
      .orderBy('createdAt', descending: false)
      .snapshots()
      .map((snap) {
    return snap.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      return DirectMessage.fromJson(data);
    }).toList();
  });
});

class DirectMessageActions {
  Future<void> sendMessage({
    required String senderUserId,
    required String senderName,
    required String receiverUserId,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final now = DateTime.now();
    final id = 'msg_${now.millisecondsSinceEpoch}';
    final msg = DirectMessage(
      id: id,
      senderUserId: senderUserId,
      senderName: senderName,
      receiverUserId: receiverUserId,
      text: trimmed,
      createdAt: now,
      isRead: false,
    );
    await FirebaseFirestore.instance
        .collection('direct_messages')
        .doc(id)
        .set(msg.toJson());
  }
}

final directMessageActionsProvider = Provider<DirectMessageActions>((ref) {
  return DirectMessageActions();
});
