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
    this.reminderMinutes = 0,
    this.commentCount = 0,
    required this.ownerUserId,
    required this.createdAt,
    required this.updatedAt,
    required this.updatedBy,
    this.version = 1,
    this.deleted = false,
    this.schemaVersion = 1,
  });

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
    String? goalTitle,
    int? reminderMinutes,
    int? commentCount,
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
      goalId: goalId ?? this.goalId,
      goalTitle: goalTitle ?? this.goalTitle,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      commentCount: commentCount ?? this.commentCount,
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
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      time: json['time'] as String,
      date: json['date'] as String,
      iconKey: json['iconKey'] as String,
      isDone: (json['isDone'] as bool?) ?? false,
      isDue: (json['isDue'] as bool?) ?? false,
      goalId: json['goalId'] as String?,
      goalTitle: json['goalTitle'] as String?,
      reminderMinutes: (json['reminderMinutes'] as int?) ?? 0,
      commentCount: (json['commentCount'] as int?) ?? 0,
      ownerUserId: (json['ownerUserId'] as String?) ?? 'savaira',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedBy: (json['updatedBy'] as String?) ?? 'savaira',
      version: (json['version'] as int?) ?? 1,
      deleted: (json['deleted'] as bool?) ?? false,
      schemaVersion: (json['schemaVersion'] as int?) ?? 1,
    );
  }
}
