class DirectMessage {
  final String id;
  final String senderUserId;
  final String senderName;
  final String receiverUserId;
  final String text;
  final DateTime createdAt;
  final bool isRead;

  const DirectMessage({
    required this.id,
    required this.senderUserId,
    required this.senderName,
    required this.receiverUserId,
    required this.text,
    required this.createdAt,
    this.isRead = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'senderUserId': senderUserId,
        'senderName': senderName,
        'receiverUserId': receiverUserId,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
        'isRead': isRead,
      };

  factory DirectMessage.fromJson(Map<String, dynamic> json) {
    DateTime parseTime(dynamic val) {
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      try {
        final dynamic dyn = val;
        if (dyn != null && dyn.toDate != null) {
          return dyn.toDate() as DateTime;
        }
      } catch (_) {}
      return DateTime.now();
    }

    return DirectMessage(
      id: (json['id'] as String?) ?? '',
      senderUserId: (json['senderUserId'] as String?) ?? '',
      senderName: (json['senderName'] as String?) ?? 'User',
      receiverUserId: (json['receiverUserId'] as String?) ?? '',
      text: (json['text'] as String?) ?? '',
      createdAt: parseTime(json['createdAt']),
      isRead: (json['isRead'] as bool?) ?? false,
    );
  }
}
