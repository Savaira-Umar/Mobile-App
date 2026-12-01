import '../models/user_settings_model.dart';

abstract class SettingsRepository {
  Future<UserSettings> getSettings({String? userId});
  Future<void> saveSettings(UserSettings settings);
}
