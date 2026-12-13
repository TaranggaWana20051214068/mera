// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cycle_log.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CycleLogAdapter extends TypeAdapter<CycleLog> {
  @override
  final typeId = 0;

  @override
  CycleLog read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    dynamic field0, field1, field2, field3, field4, field5;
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
        default:
          reader.read();
      }
    }
    return CycleLog(
      id: field0 as String,
      startDate: field1 as DateTime,
      endDate: field2 as DateTime?,
      symptoms: field3 == null ? const [] : (field3 as List).cast<String>(),
      mood: field4 as String?,
      notes: field5 as String?,
    );
  }

  @override
  void write(BinaryWriter writer, CycleLog obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.startDate)
      ..writeByte(2)
      ..write(obj.endDate)
      ..writeByte(3)
      ..write(obj.symptoms)
      ..writeByte(4)
      ..write(obj.mood)
      ..writeByte(5)
      ..write(obj.notes);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CycleLogAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
