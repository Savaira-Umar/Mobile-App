import '../../core/constants/app_users.dart';

class PrayerEntry {
  final String status; // 'none', 'completed', 'missed'
  final String time;

  const PrayerEntry({
    this.status = 'none',
    required this.time,
  });

  bool get isDone => status == 'completed';
  bool get isMissed => status == 'missed';

  PrayerEntry copyWith({
    String? status,
    String? time,
  }) {
    return PrayerEntry(
      status: status ?? this.status,
      time: time ?? this.time,
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'isDone': isDone,
        'time': time,
      };

  factory PrayerEntry.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] as String?;
    final legacyDone = (json['isDone'] as bool?) ?? false;
    return PrayerEntry(
      status: rawStatus ?? (legacyDone ? 'completed' : 'none'),
      time: (json['time'] as String?) ?? '12:00 PM',
    );
  }
}

class NamazRecord {
  final String id;
  final String date; // YYYY-MM-DD
  final PrayerEntry fajr;
  final PrayerEntry zuhar;
  final PrayerEntry asar;
  final PrayerEntry maghrib;
  final PrayerEntry isha;

  final Map<String, dynamic>? conflict;

  // Required audit fields
  final String ownerUserId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String updatedBy;
  final int version;
  final bool deleted;
  final int schemaVersion;

  const NamazRecord({
    required this.id,
    required this.date,
    required this.fajr,
    required this.zuhar,
    required this.asar,
    required this.maghrib,
    required this.isha,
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

  int get completedCount {
    int count = 0;
    if (fajr.isDone) count++;
    if (zuhar.isDone) count++;
    if (asar.isDone) count++;
    if (maghrib.isDone) count++;
    if (isha.isDone) count++;
    return count;
  }

  factory NamazRecord.defaultForDate(
    String date, {
    String ownerUserId = AppUsers.savairaUid,
  }) {
    final now = DateTime.now();
    return NamazRecord(
      id: '${ownerUserId}_namaz_$date',
      date: date,
      fajr: const PrayerEntry(status: 'none', time: '05:15 AM'),
      zuhar: const PrayerEntry(status: 'none', time: '12:30 PM'),
      asar: const PrayerEntry(status: 'none', time: '04:30 PM'),
      maghrib: const PrayerEntry(status: 'none', time: '06:15 PM'),
      isha: const PrayerEntry(status: 'none', time: '08:00 PM'),
      ownerUserId: ownerUserId,
      createdAt: now,
      updatedAt: now,
      updatedBy: ownerUserId,
      version: 1,
      deleted: false,
      schemaVersion: 1,
    );
  }

  NamazRecord copyWith({
    String? id,
    String? date,
    PrayerEntry? fajr,
    PrayerEntry? zuhar,
    PrayerEntry? asar,
    PrayerEntry? maghrib,
    PrayerEntry? isha,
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
    return NamazRecord(
      id: id ?? this.id,
      date: date ?? this.date,
      fajr: fajr ?? this.fajr,
      zuhar: zuhar ?? this.zuhar,
      asar: asar ?? this.asar,
      maghrib: maghrib ?? this.maghrib,
      isha: isha ?? this.isha,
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
      'date': date,
      'fajr': fajr.toJson(),
      'zuhar': zuhar.toJson(),
      'asar': asar.toJson(),
      'maghrib': maghrib.toJson(),
      'isha': isha.toJson(),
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

  factory NamazRecord.fromJson(Map<String, dynamic> json) {
    return NamazRecord(
      id: json['id'] as String,
      date: (json['date'] as String?) ?? '',
      fajr: PrayerEntry.fromJson(
          Map<String, dynamic>.from((json['fajr'] as Map?) ?? {})),
      zuhar: PrayerEntry.fromJson(
          Map<String, dynamic>.from((json['zuhar'] as Map?) ?? {})),
      asar: PrayerEntry.fromJson(
          Map<String, dynamic>.from((json['asar'] as Map?) ?? {})),
      maghrib: PrayerEntry.fromJson(
          Map<String, dynamic>.from((json['maghrib'] as Map?) ?? {})),
      isha: PrayerEntry.fromJson(
          Map<String, dynamic>.from((json['isha'] as Map?) ?? {})),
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
