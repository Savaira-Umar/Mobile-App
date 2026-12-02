import '../../core/constants/app_users.dart';
import '../../domain/models/user_settings_model.dart';
import '../../domain/repositories/settings_repository.dart';
import 'local_json_storage.dart';

class LocalSettingsRepository implements SettingsRepository {
  static const String _filename = 'settings.json';
  Map<String, UserSettings>? _cachedSettings;

  Future<Map<String, UserSettings>> _ensureLoaded() async {
    if (_cachedSettings != null) return _cachedSettings!;

    final data = await LocalJsonStorage.readJson(_filename);
    _cachedSettings = {};
    if (data is List) {
      for (final item in data) {
        final s = UserSettings.fromJson(Map<String, dynamic>.from(item as Map));
        _cachedSettings![s.ownerUserId] = s;
      }
    } else if (data is Map) {
      final legacy = UserSettings.fromJson(Map<String, dynamic>.from(data));
      _cachedSettings![legacy.ownerUserId] = legacy;
    }
    return _cachedSettings!;
  }

  Future<void> _persist() async {
    if (_cachedSettings == null) return;
    final list = _cachedSettings!.values.map((s) => s.toJson()).toList();
    await LocalJsonStorage.writeJson(_filename, list);
  }

  @override
  Future<UserSettings> getSettings({String? userId}) async {
    final map = await _ensureLoaded();
    final uid = userId ?? AppUsers.savairaUid;
    if (!map.containsKey(uid)) {
      final now = DateTime.now();
      map[uid] = UserSettings(
        id: 'settings_$uid',
        ownerUserId: uid,
        createdAt: now,
        updatedAt: now,
        updatedBy: uid,
      );
      await _persist();
    }
    return map[uid]!;
  }

  @override
  Future<void> saveSettings(UserSettings settings) async {
    final map = await _ensureLoaded();
    final current = map[settings.ownerUserId];
    map[settings.ownerUserId] = settings.copyWith(
      updatedAt: DateTime.now(),
      updatedBy: settings.ownerUserId,
      version: current != null ? current.version + 1 : 1,
    );
    await _persist();
  }
}
