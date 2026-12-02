import '../../core/constants/app_users.dart';

class GoalItem {
  final String id;
  final String title;
  final String description;
  final String targetDate; // YYYY-MM-DD
  final String iconKey;
  final int completedTasks;
  final int totalTasks;

  final Map<String, dynamic>? conflict;

  // Required audit fields
  final String ownerUserId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String updatedBy;
  final int version;
  final bool deleted;
  final int schemaVersion;

  const GoalItem({
    required this.id,
    required this.title,
    this.description = '',
    required this.targetDate,
    required this.iconKey,
    this.completedTasks = 0,
    this.totalTasks = 0,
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

  double get progressPercentage {
    if (totalTasks == 0) return 0.0;
    return (completedTasks / totalTasks).clamp(0.0, 1.0);
  }

  GoalItem copyWith({
    String? id,
    String? title,
    String? description,
    String? targetDate,
    String? iconKey,
    int? completedTasks,
    int? totalTasks,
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
    return GoalItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      targetDate: targetDate ?? this.targetDate,
      iconKey: iconKey ?? this.iconKey,
      completedTasks: completedTasks ?? this.completedTasks,
      totalTasks: totalTasks ?? this.totalTasks,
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
      'targetDate': targetDate,
      'iconKey': iconKey,
      'completedTasks': completedTasks,
      'totalTasks': totalTasks,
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

  factory GoalItem.fromJson(Map<String, dynamic> json) {
    return GoalItem(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      targetDate: (json['targetDate'] as String?) ?? '',
      iconKey: (json['iconKey'] as String?) ?? 'book',
      completedTasks: (json['completedTasks'] as int?) ?? 0,
      totalTasks: (json['totalTasks'] as int?) ?? 0,
      conflict: json['conflict'] is Map
          ? Map<String, dynamic>.from(json['conflict'] as Map)
          : null,
      ownerUserId:
          (json['ownerUserId'] as String?) ?? AppUsers.savairaUid,
      createdAt: json['createdAt'] is String
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] is String
          ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedBy: (json['updatedBy'] as String?) ?? AppUsers.savairaUid,
      version: (json['version'] as int?) ?? 1,
      deleted: (json['deleted'] as bool?) ?? false,
      schemaVersion: (json['schemaVersion'] as int?) ?? 1,
    );
  }
}
