import 'package:hive_ce/hive.dart';

import '../../../core/constants/app_constants.dart';
import 'user_settings.dart';

class SettingsRepository {
  SettingsRepository(this._box);
  final Box<UserSettings> _box;

  UserSettings load() =>
      _box.get(AppConstants.settingsKey) ?? const UserSettings();

  Future<void> save(UserSettings s) => _box.put(AppConstants.settingsKey, s);
}
