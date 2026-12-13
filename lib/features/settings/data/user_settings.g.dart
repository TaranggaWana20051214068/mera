// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_settings.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class UserSettingsAdapter extends TypeAdapter<UserSettings> {
  @override
  final typeId = 1;

  @override
  UserSettings read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    dynamic field0,
        field1,
        field2,
        field3,
        field4,
        field5,
        field6,
        field7,
        field8;
    for (var i = 0; i < numOfFields; i++) {
      switch (reader.readByte()) {
        case 0:
          field0 = reader.read();
        case 1:
          field1 = reader.read();
        case 2:
          field2 = reader.read();
        case 3:
          field3 = reader.read();
        case 4:
          field4 = reader.read();
        case 5:
          field5 = reader.read();
        case 6:
          field6 = reader.read();
        case 7:
          field7 = reader.read();
        case 8:
          field8 = reader.read();
        default:
          reader.read();
      }
    }
    return UserSettings(
      defaultCycleLength: field0 == null
          ? AppConstants.defaultCycleLength
          : (field0 as num).toInt(),
      defaultPeriodLength: field1 == null
          ? AppConstants.defaultPeriodLength
          : (field1 as num).toInt(),
      reminderEnabled: field2 == null ? true : field2 as bool,
      reminderDaysBefore: field3 == null
          ? AppConstants.defaultReminderDaysBefore
          : (field3 as num).toInt(),
      themeMode: field4 == null ? 'system' : field4 as String,
      appLockEnabled: field5 == null ? false : field5 as bool,
      fertileReminderEnabled: field6 == null ? false : field6 as bool,
      discreetNotifications: field7 == null ? false : field7 as bool,
      onboardingCompleted: field8 == null ? false : field8 as bool,
    );
  }

  @override
  void write(BinaryWriter writer, UserSettings obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.defaultCycleLength)
      ..writeByte(1)
      ..write(obj.defaultPeriodLength)
      ..writeByte(2)
      ..write(obj.reminderEnabled)
      ..writeByte(3)
      ..write(obj.reminderDaysBefore)
      ..writeByte(4)
      ..write(obj.themeMode)
      ..writeByte(5)
      ..write(obj.appLockEnabled)
      ..writeByte(6)
      ..write(obj.fertileReminderEnabled)
      ..writeByte(7)
      ..write(obj.discreetNotifications)
      ..writeByte(8)
      ..write(obj.onboardingCompleted);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserSettingsAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
