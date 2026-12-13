import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../../../core/constants/app_constants.dart';
import '../data/settings_repository.dart';
import '../data/user_settings.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(
      Hive.box<UserSettings>(AppConstants.userSettingsBox)),
);

class SettingsNotifier extends Notifier<UserSettings> {
  @override
  UserSettings build() => ref.read(settingsRepositoryProvider).load();

  Future<void> update(UserSettings Function(UserSettings) change) async {
    final next = change(state);
    state = next;
    await ref.read(settingsRepositoryProvider).save(next);
  }

  void reload() => state = ref.read(settingsRepositoryProvider).load();
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, UserSettings>(SettingsNotifier.new);
