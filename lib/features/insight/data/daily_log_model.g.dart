// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'daily_log_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class DailyLogAdapter extends TypeAdapter<DailyLog> {
  @override
  final typeId = 2;

  @override
  DailyLog read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    dynamic field0, field1, field2, field3, field4;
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
        default:
          reader.read();
      }
    }
    return DailyLog(
      dateKey: field0 as String,
      flowIntensity: field1 == null ? 'none' : field1 as String,
      symptoms: field2 == null ? const [] : (field2 as List).cast<String>(),
      lateFactors: field3 == null ? const [] : (field3 as List).cast<String>(),
      notes: field4 as String?,
    );
  }

  @override
  void write(BinaryWriter writer, DailyLog obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.dateKey)
      ..writeByte(1)
      ..write(obj.flowIntensity)
      ..writeByte(2)
      ..write(obj.symptoms)
      ..writeByte(3)
      ..write(obj.lateFactors)
      ..writeByte(4)
      ..write(obj.notes);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailyLogAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
