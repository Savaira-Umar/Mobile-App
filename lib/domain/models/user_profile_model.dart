import '../../core/constants/app_users.dart';

class UserProfile {
  final String id;
  final String userId;
  final String displayName;
  final String email;
  final String? avatarPath;
  final String? avatarBase64; // Compressed JPEG (256x256, <150 KB) synced in Firestore

  // Salted SHA-256 hash for User 2 authentication gate (no plaintext!)
  final String? user2NameHash;
  final String? user2PinHash;
  final String? user2Salt;
  final bool isUser2Configured;

  // Required audit fields
  final String ownerUserId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String updatedBy;
  final int version;
  final bool deleted;
  final int schemaVersion;

  const UserProfile({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.email,
    this.avatarPath,
    this.avatarBase64,
    this.user2NameHash,
    this.user2PinHash,
    this.user2Salt,
    this.isUser2Configured = false,
    required this.ownerUserId,
    required this.createdAt,
    required this.updatedAt,
    required this.updatedBy,
    this.version = 1,
    this.deleted = false,
    this.schemaVersion = 1,
  });

  UserProfile copyWith({
    String? id,
    String? userId,
    String? displayName,
    String? email,
    String? avatarPath,
    String? avatarBase64,
    String? user2NameHash,
    String? user2PinHash,
    String? user2Salt,
    bool? isUser2Configured,
    String? ownerUserId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? updatedBy,
    int? version,
    bool? deleted,
    int? schemaVersion,
  }) {
    return UserProfile(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      avatarPath: avatarPath ?? this.avatarPath,
      avatarBase64: avatarBase64 ?? this.avatarBase64,
      user2NameHash: user2NameHash ?? this.user2NameHash,
      user2PinHash: user2PinHash ?? this.user2PinHash,
      user2Salt: user2Salt ?? this.user2Salt,
      isUser2Configured: isUser2Configured ?? this.isUser2Configured,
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
      'userId': userId,
      'displayName': displayName,
      'email': email,
      'avatarPath': avatarPath,
      'avatarBase64': avatarBase64,
      'user2NameHash': user2NameHash,
      'user2PinHash': user2PinHash,
      'user2Salt': user2Salt,
      'isUser2Configured': isUser2Configured,
      'ownerUserId': ownerUserId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'updatedBy': updatedBy,
      'version': version,
      'deleted': deleted,
      'schemaVersion': schemaVersion,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      userId: (json['userId'] as String?) ?? AppUsers.savairaUid,
      displayName: (json['displayName'] as String?) ?? 'Savaira',
      email: (json['email'] as String?) ?? '',
      avatarPath: json['avatarPath'] as String?,
      avatarBase64: json['avatarBase64'] as String?,
      user2NameHash: json['user2NameHash'] as String?,
      user2PinHash: json['user2PinHash'] as String?,
      user2Salt: json['user2Salt'] as String?,
      isUser2Configured: (json['isUser2Configured'] as bool?) ?? false,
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
