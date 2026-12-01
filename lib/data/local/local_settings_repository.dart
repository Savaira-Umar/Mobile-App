import '../../domain/models/user_settings_model.dart';
import '../../domain/repositories/settings_repository.dart';
import 'local_json_storage.dart';

class LocalSettingsRepository implements SettingsRepository {
  static const String _filename = 'settings.json';
  UserSettings? _cachedSettings;

  Future<UserSettings> _ensureLoaded() async {
    if (_cachedSettings != null) return _cachedSettings!;

    final data = await LocalJsonStorage.readJson(_filename);
    if (data is Map) {
      _cachedSettings = UserSettings.fromJson(Map<String, dynamic>.from(data));
    } else {
      final now = DateTime.now();
      _cachedSettings = UserSettings(
        id: 'settings_savaira',
        ownerUserId: 'savaira',
        createdAt: now,
        updatedAt: now,
        updatedBy: 'savaira',
      );
      await _persist();
    }
    return _cachedSettings!;
  }

  Future<void> _persist() async {
    if (_cachedSettings == null) return;
    await LocalJsonStorage.writeJson(_filename, _cachedSettings!.toJson());
  }

  @override
  Future<UserSettings> getSettings({String? userId}) async {
    return await _ensureLoaded();
  }

  @override
  Future<void> saveSettings(UserSettings settings) async {
    final current = await _ensureLoaded();
    _cachedSettings = settings.copyWith(
      updatedAt: DateTime.now(),
      version: current.version + 1,
    );
    await _persist();
  }
}
