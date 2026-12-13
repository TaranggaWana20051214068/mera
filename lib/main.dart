import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app.dart';
import 'core/constants/app_constants.dart';
import 'core/services/notification_service.dart';
import 'features/cycle/data/cycle_log.dart';
import 'features/insight/data/daily_log_model.dart';
import 'features/settings/data/user_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting('id_ID');
  Intl.defaultLocale = 'id_ID';

  await Hive.initFlutter();
  Hive
    ..registerAdapter(CycleLogAdapter())
    ..registerAdapter(UserSettingsAdapter())
    ..registerAdapter(DailyLogAdapter());
  await Hive.openBox<CycleLog>(AppConstants.cycleLogsBox);
  await Hive.openBox<UserSettings>(AppConstants.userSettingsBox);
  await Hive.openBox<DailyLog>(AppConstants.dailyLogsBox);

  await NotificationService.instance.init();

  runApp(const ProviderScope(child: MeraApp()));
}
