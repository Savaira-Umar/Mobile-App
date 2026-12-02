import '../../core/constants/app_users.dart';

class CommentItem {
  final String id;
  final String taskId;
  final String authorName;
  final String authorUserId;
  final String text;
  final DateTime timestamp;

  // Required audit fields
  final String ownerUserId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String updatedBy;
  final int version;
  final bool deleted;
  final int schemaVersion;

  const CommentItem({
    required this.id,
    required this.taskId,
    required this.authorName,
    required this.authorUserId,
    required this.text,
    required this.timestamp,
    required this.ownerUserId,
    required this.createdAt,
    required this.updatedAt,
    required this.updatedBy,
    this.version = 1,
    this.deleted = false,
    this.schemaVersion = 1,
  });

  CommentItem copyWith({
    String? id,
    String? taskId,
    String? authorName,
    String? authorUserId,
    String? text,
    DateTime? timestamp,
    String? ownerUserId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? updatedBy,
    int? version,
    bool? deleted,
    int? schemaVersion,
  }) {
    return CommentItem(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      authorName: authorName ?? this.authorName,
      authorUserId: authorUserId ?? this.authorUserId,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      version: version ?? this.version,
      deleted: deleted ?? this.deleted,
      schemaVersion: schemaVersion ?? this.schemaVersion,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'taskId': taskId,
      'authorName': authorName,
      'authorUserId': authorUserId,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'ownerUserId': ownerUserId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'updatedBy': updatedBy,
      'version': version,
      'deleted': deleted,
      'schemaVersion': schemaVersion,
    };
  }

  factory CommentItem.fromJson(Map<String, dynamic> json) {
    return CommentItem(
      id: json['id'] as String,
      taskId: json['taskId'] as String,
      authorName: json['authorName'] as String,
      authorUserId: json['authorUserId'] as String,
      text: json['text'] as String,
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
      ownerUserId:
          (json['ownerUserId'] as String?) ?? AppUsers.savairaUid,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedBy: (json['updatedBy'] as String?) ?? AppUsers.savairaUid,
      version: (json['version'] as int?) ?? 1,
      deleted: (json['deleted'] as bool?) ?? false,
      schemaVersion: (json['schemaVersion'] as int?) ?? 1,
    );
  }
}
