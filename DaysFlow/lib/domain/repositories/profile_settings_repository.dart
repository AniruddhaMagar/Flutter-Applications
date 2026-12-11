import 'package:daysflow/domain/entities/user_settings.dart';

abstract interface class ProfileSettingsRepository {
  Future<UserProfile> getProfile();

  Future<void> saveProfile(UserProfile profile);

  Future<AppSettings> getSettings();

  Future<void> saveSettings(AppSettings settings);

  Future<void> clearAllData();
}
