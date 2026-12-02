import '../../core/constants/app_users.dart';

class UserSettings {
  final String id;
  final bool notificationsEnabled;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool silentMode;
  final String morningSummaryTime;
  final String nightReminderTime;
  final int defaultReminderOffset; // in minutes
  final String customRingtone;

  // Required audit fields
  final String ownerUserId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String updatedBy;
  final int version;
  final bool deleted;
  final int schemaVersion;

  const UserSettings({
    required this.id,
    this.notificationsEnabled = true,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.silentMode = false,
    this.morningSummaryTime = '08:00 AM',
    this.nightReminderTime = '09:30 PM',
    this.defaultReminderOffset = 5,
    this.customRingtone = 'Default System Tone',
    required this.ownerUserId,
    required this.createdAt,
    required this.updatedAt,
    required this.updatedBy,
    this.version = 1,
    this.deleted = false,
    this.schemaVersion = 1,
  });

  UserSettings copyWith({
    String? id,
    bool? notificationsEnabled,
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? silentMode,
    String? morningSummaryTime,
    String? nightReminderTime,
    int? defaultReminderOffset,
    String? customRingtone,
    String? ownerUserId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? updatedBy,
    int? version,
    bool? deleted,
    int? schemaVersion,
  }) {
    return UserSettings(
      id: id ?? this.id,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      silentMode: silentMode ?? this.silentMode,
      morningSummaryTime: morningSummaryTime ?? this.morningSummaryTime,
      nightReminderTime: nightReminderTime ?? this.nightReminderTime,
      defaultReminderOffset:
          defaultReminderOffset ?? this.defaultReminderOffset,
      customRingtone: customRingtone ?? this.customRingtone,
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
      'notificationsEnabled': notificationsEnabled,
      'soundEnabled': soundEnabled,
      'vibrationEnabled': vibrationEnabled,
      'silentMode': silentMode,
      'morningSummaryTime': morningSummaryTime,
      'nightReminderTime': nightReminderTime,
      'defaultReminderOffset': defaultReminderOffset,
      'customRingtone': customRingtone,
      'ownerUserId': ownerUserId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'updatedBy': updatedBy,
      'version': version,
      'deleted': deleted,
      'schemaVersion': schemaVersion,
    };
  }

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      id: json['id'] as String,
      notificationsEnabled: (json['notificationsEnabled'] as bool?) ?? true,
      soundEnabled: (json['soundEnabled'] as bool?) ?? true,
      vibrationEnabled: (json['vibrationEnabled'] as bool?) ?? true,
      silentMode: (json['silentMode'] as bool?) ?? false,
      morningSummaryTime: (json['morningSummaryTime'] as String?) ?? '08:00 AM',
      nightReminderTime: (json['nightReminderTime'] as String?) ?? '09:30 PM',
      defaultReminderOffset: (json['defaultReminderOffset'] as int?) ?? 5,
      customRingtone:
          (json['customRingtone'] as String?) ?? 'Default System Tone',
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
