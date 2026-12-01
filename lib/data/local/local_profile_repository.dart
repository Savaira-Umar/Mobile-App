import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/models/user_profile_model.dart';
import '../../domain/repositories/profile_repository.dart';
import 'auth_service.dart';
import 'local_json_storage.dart';

class LocalProfileRepository implements ProfileRepository {
  static const String _filename = 'profiles.json';
  Map<String, UserProfile>? _cachedProfiles;

  String _generateSalt([int length = 16]) {
    final random = Random.secure();
    final values = List<int>.generate(length, (i) => random.nextInt(256));
    return values.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  String _hashWithSalt(String input, String salt) {
    final bytes = utf8.encode('$salt:$input');
    return sha256.convert(bytes).toString();
  }

  Future<Map<String, UserProfile>> _ensureLoaded() async {
    if (_cachedProfiles != null) return _cachedProfiles!;

    final data = await LocalJsonStorage.readJson(_filename);
    _cachedProfiles = {};
    if (data is List) {
      for (final item in data) {
        final p = UserProfile.fromJson(Map<String, dynamic>.from(item as Map));
        _cachedProfiles![p.userId] = p;
      }
    }

    final now = DateTime.now();
    for (final acc in AuthService.accounts) {
      _cachedProfiles!.putIfAbsent(
        acc.userId,
        () => UserProfile(
          id: 'profile_${acc.userId}',
          userId: acc.userId,
          displayName: acc.displayName,
          email: acc.email,
          isUser2Configured: true,
          ownerUserId: acc.userId,
          createdAt: now,
          updatedAt: now,
          updatedBy: acc.userId,
        ),
      );
    }
    await _persist();
    return _cachedProfiles!;
  }

  Future<void> _persist() async {
    if (_cachedProfiles == null) return;
    final list = _cachedProfiles!.values.map((p) => p.toJson()).toList();
    await LocalJsonStorage.writeJson(_filename, list);
  }

  @override
  Future<UserProfile> getProfile({String? userId}) async {
    final profiles = await _ensureLoaded();
    final target = userId ?? 'savaira';
    return profiles[target] ?? profiles.values.first;
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    final profiles = await _ensureLoaded();
    final current = profiles[profile.userId];
    profiles[profile.userId] = profile.copyWith(
      updatedAt: DateTime.now(),
      updatedBy: profile.userId,
      version: current != null ? current.version + 1 : 1,
    );
    await _persist();
  }

  @override
  Future<void> setupUser2(String name, String pin) async {
    final profile = await getProfile(userId: 'savaira');
    final salt = _generateSalt();
    final nameHash = _hashWithSalt(name.trim().toLowerCase(), salt);
    final pinHash = _hashWithSalt(pin.trim(), salt);

    await saveProfile(
      profile.copyWith(
        user2Salt: salt,
        user2NameHash: nameHash,
        user2PinHash: pinHash,
        isUser2Configured: true,
      ),
    );
  }

  @override
  Future<bool> verifyUser2Credentials(String name, String pin) async {
    final profile = await getProfile(userId: 'savaira');
    if (profile.user2Salt != null &&
        profile.user2NameHash != null &&
        profile.user2PinHash != null) {
      final salt = profile.user2Salt!;
      return _hashWithSalt(name.trim().toLowerCase(), salt) ==
              profile.user2NameHash &&
          _hashWithSalt(pin.trim(), salt) == profile.user2PinHash;
    }
    return false;
  }

  @override
  Future<void> saveAvatar(String imagePath, {String userId = 'savaira'}) async {
    final profile = await getProfile(userId: userId);
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final targetFile = File('${appDir.path}/avatar_$userId.jpg');
      final source = File(imagePath);
      if (await source.exists()) {
        await source.copy(targetFile.path);
        await saveProfile(profile.copyWith(avatarPath: targetFile.path));
        return;
      }
    } catch (_) {}
    await saveProfile(profile.copyWith(avatarPath: imagePath));
  }
}
