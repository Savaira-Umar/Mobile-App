import '../../core/constants/app_users.dart';

class NightReview {
  final String id;
  final String date; // YYYY-MM-DD
  final int completedTasks;
  final int pendingTasks;
  final String reflections;
  final String tomorrowPlan;

  // Required audit fields
  final String ownerUserId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String updatedBy;
  final int version;
  final bool deleted;
  final int schemaVersion;

  const NightReview({
    required this.id,
    required this.date,
    required this.completedTasks,
    required this.pendingTasks,
    this.reflections = '',
    this.tomorrowPlan = '',
    required this.ownerUserId,
    required this.createdAt,
    required this.updatedAt,
    required this.updatedBy,
    this.version = 1,
    this.deleted = false,
    this.schemaVersion = 1,
  });

  NightReview copyWith({
    String? id,
    String? date,
    int? completedTasks,
    int? pendingTasks,
    String? reflections,
    String? tomorrowPlan,
    String? ownerUserId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? updatedBy,
    int? version,
    bool? deleted,
    int? schemaVersion,
  }) {
    return NightReview(
      id: id ?? this.id,
      date: date ?? this.date,
      completedTasks: completedTasks ?? this.completedTasks,
      pendingTasks: pendingTasks ?? this.pendingTasks,
      reflections: reflections ?? this.reflections,
      tomorrowPlan: tomorrowPlan ?? this.tomorrowPlan,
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
      'date': date,
      'completedTasks': completedTasks,
      'pendingTasks': pendingTasks,
      'reflections': reflections,
      'tomorrowPlan': tomorrowPlan,
      'ownerUserId': ownerUserId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'updatedBy': updatedBy,
      'version': version,
      'deleted': deleted,
      'schemaVersion': schemaVersion,
    };
  }

  factory NightReview.fromJson(Map<String, dynamic> json) {
    return NightReview(
      id: json['id'] as String,
      date: json['date'] as String,
      completedTasks: (json['completedTasks'] as int?) ?? 0,
      pendingTasks: (json['pendingTasks'] as int?) ?? 0,
      reflections: (json['reflections'] as String?) ?? '',
      tomorrowPlan: (json['tomorrowPlan'] as String?) ?? '',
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
