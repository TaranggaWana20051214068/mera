import 'package:hive_ce/hive.dart';

import '../../../core/constants/app_constants.dart';

part 'user_settings.g.dart';

@HiveType(typeId: 1)
class UserSettings {
  const UserSettings({
    this.defaultCycleLength = AppConstants.defaultCycleLength,
    this.defaultPeriodLength = AppConstants.defaultPeriodLength,
    this.reminderEnabled = true,
    this.reminderDaysBefore = AppConstants.defaultReminderDaysBefore,
    this.themeMode = 'system',
    this.appLockEnabled = false,
    this.fertileReminderEnabled = false,
    this.discreetNotifications = false,
    this.onboardingCompleted = false,
  });

  @HiveField(0)
  final int defaultCycleLength;
  @HiveField(1)
  final int defaultPeriodLength;
  @HiveField(2)
  final bool reminderEnabled;
  @HiveField(3)
  final int reminderDaysBefore;
  @HiveField(4, defaultValue: 'system')
  final String themeMode;
  @HiveField(5, defaultValue: false)
  final bool appLockEnabled;
  @HiveField(6, defaultValue: false)
  final bool fertileReminderEnabled;
  @HiveField(7, defaultValue: false)
  final bool discreetNotifications;
  @HiveField(8, defaultValue: false)
  final bool onboardingCompleted;

  UserSettings copyWith({
    int? defaultCycleLength,
    int? defaultPeriodLength,
    bool? reminderEnabled,
    int? reminderDaysBefore,
    String? themeMode,
    bool? appLockEnabled,
    bool? fertileReminderEnabled,
    bool? discreetNotifications,
    bool? onboardingCompleted,
  }) =>
      UserSettings(
        defaultCycleLength: defaultCycleLength ?? this.defaultCycleLength,
        defaultPeriodLength: defaultPeriodLength ?? this.defaultPeriodLength,
        reminderEnabled: reminderEnabled ?? this.reminderEnabled,
        reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
        themeMode: themeMode ?? this.themeMode,
        appLockEnabled: appLockEnabled ?? this.appLockEnabled,
        fertileReminderEnabled:
            fertileReminderEnabled ?? this.fertileReminderEnabled,
        discreetNotifications:
            discreetNotifications ?? this.discreetNotifications,
        onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      );

  Map<String, dynamic> toJson() => {
        'defaultCycleLength': defaultCycleLength,
        'defaultPeriodLength': defaultPeriodLength,
        'reminderEnabled': reminderEnabled,
        'reminderDaysBefore': reminderDaysBefore,
        'themeMode': themeMode,
        'appLockEnabled': appLockEnabled,
        'fertileReminderEnabled': fertileReminderEnabled,
        'discreetNotifications': discreetNotifications,
        'onboardingCompleted': onboardingCompleted,
      };

  factory UserSettings.fromJson(Map<String, dynamic> j) => UserSettings(
        defaultCycleLength:
            (j['defaultCycleLength'] as int?) ?? AppConstants.defaultCycleLength,
        defaultPeriodLength: (j['defaultPeriodLength'] as int?) ??
            AppConstants.defaultPeriodLength,
        reminderEnabled: (j['reminderEnabled'] as bool?) ?? true,
        reminderDaysBefore: (j['reminderDaysBefore'] as int?) ??
            AppConstants.defaultReminderDaysBefore,
        themeMode: (j['themeMode'] as String?) ?? 'system',
        appLockEnabled: (j['appLockEnabled'] as bool?) ?? false,
        fertileReminderEnabled: (j['fertileReminderEnabled'] as bool?) ?? false,
        discreetNotifications: (j['discreetNotifications'] as bool?) ?? false,
        onboardingCompleted: (j['onboardingCompleted'] as bool?) ?? false,
      );
}
