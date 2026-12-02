import '../../core/constants/app_users.dart';

class TaskItem {
  final String id;
  final String title;
  final String description;
  final String time;
  final String date; // YYYY-MM-DD
  final String iconKey;
  final bool isDone;
  final bool isDue;
  final String? goalId;
  final String? goalTitle;
  final int reminderMinutes;
  final int commentCount;

  // Offline two-user conflict record when both edit same field offline
  final Map<String, dynamic>? conflict;

  // Required audit fields
  final String ownerUserId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String updatedBy;
  final int version;
  final bool deleted;
  final int schemaVersion;

  const TaskItem({
    required this.id,
    required this.title,
    this.description = '',
    required this.time,
    required this.date,
    required this.iconKey,
    this.isDone = false,
    this.isDue = false,
    this.goalId,
    this.goalTitle,
    this.reminderMinutes = 5,
    this.commentCount = 0,
    this.conflict,
    required this.ownerUserId,
    required this.createdAt,
    required this.updatedAt,
    required this.updatedBy,
    this.version = 1,
    this.deleted = false,
    this.schemaVersion = 1,
  });

  bool get hasConflict => conflict != null && conflict!.isNotEmpty;

  TaskItem copyWith({
    String? id,
    String? title,
    String? description,
    String? time,
    String? date,
    String? iconKey,
    bool? isDone,
    bool? isDue,
    String? goalId,
    bool clearGoal = false,
    String? goalTitle,
    int? reminderMinutes,
    int? commentCount,
    Map<String, dynamic>? conflict,
    bool clearConflict = false,
    String? ownerUserId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? updatedBy,
    int? version,
    bool? deleted,
    int? schemaVersion,
  }) {
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      time: time ?? this.time,
      date: date ?? this.date,
      iconKey: iconKey ?? this.iconKey,
      isDone: isDone ?? this.isDone,
      isDue: isDue ?? this.isDue,
      goalId: clearGoal ? null : (goalId ?? this.goalId),
      goalTitle: clearGoal ? null : (goalTitle ?? this.goalTitle),
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      commentCount: commentCount ?? this.commentCount,
      conflict: clearConflict ? null : (conflict ?? this.conflict),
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
      'title': title,
      'description': description,
      'time': time,
      'date': date,
      'iconKey': iconKey,
      'isDone': isDone,
      'isDue': isDue,
      'goalId': goalId,
      'goalTitle': goalTitle,
      'reminderMinutes': reminderMinutes,
      'commentCount': commentCount,
      'conflict': conflict,
      'ownerUserId': ownerUserId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'updatedBy': updatedBy,
      'version': version,
      'deleted': deleted,
      'schemaVersion': schemaVersion,
    };
  }

  factory TaskItem.fromJson(Map<String, dynamic> json) {
    return TaskItem(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      time: (json['time'] as String?) ?? '09:00 AM',
      date: (json['date'] as String?) ?? '',
      iconKey: (json['iconKey'] as String?) ?? 'book',
      isDone: (json['isDone'] as bool?) ?? false,
      isDue: (json['isDue'] as bool?) ?? false,
      goalId: json['goalId'] as String?,
      goalTitle: json['goalTitle'] as String?,
      reminderMinutes: (json['reminderMinutes'] as int?) ?? 5,
      commentCount: (json['commentCount'] as int?) ?? 0,
      conflict: json['conflict'] is Map
          ? Map<String, dynamic>.from(json['conflict'] as Map)
          : null,
      ownerUserId:
          (json['ownerUserId'] as String?) ?? AppUsers.savairaUid,
      createdAt: _parseTimestamp(json['createdAt']),
      updatedAt: _parseTimestamp(json['updatedAt']),
      updatedBy: (json['updatedBy'] as String?) ?? AppUsers.savairaUid,
      version: (json['version'] as int?) ?? 1,
      deleted: (json['deleted'] as bool?) ?? false,
      schemaVersion: (json['schemaVersion'] as int?) ?? 1,
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    try {
      // Supports Firestore Timestamp .toDate() without tight import coupling in domain
      final dynamic dyn = value;
      if (dyn != null && dyn.toDate != null) {
        return dyn.toDate() as DateTime;
      }
    } catch (_) {}
    return DateTime.now();
  }
}
