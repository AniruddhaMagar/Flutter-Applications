import 'package:daysflow/data/database/app_database.dart';
import 'package:daysflow/domain/entities/user_settings.dart';
import 'package:daysflow/domain/repositories/profile_settings_repository.dart';

class MockProfileSettingsRepository implements ProfileSettingsRepository {
  MockProfileSettingsRepository(this._db);

  final AppDatabase _db;

  @override
  Future<UserProfile> getProfile() async => _db.profile;

  @override
  Future<void> saveProfile(UserProfile profile) async {
    _db.profile = profile;
    await _db.persist();
  }

  @override
  Future<AppSettings> getSettings() async => _db.settings;

  @override
  Future<void> saveSettings(AppSettings settings) async {
    _db.settings = settings;
    await _db.persist();
  }

  @override
  Future<void> clearAllData() async {
    await _db.resetAll();
  }
}
