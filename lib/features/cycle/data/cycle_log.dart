import 'package:hive_ce/hive.dart';

part 'cycle_log.g.dart';

@HiveType(typeId: 0)
class CycleLog {
  CycleLog({
    required this.id,
    required this.startDate,
    this.endDate,
    this.symptoms = const [],
    this.mood,
    this.notes,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final DateTime startDate;
  @HiveField(2)
  final DateTime? endDate;
  @HiveField(3)
  final List<String> symptoms;
  @HiveField(4)
  final String? mood;
  @HiveField(5)
  final String? notes;

  CycleLog copyWith({
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    List<String>? symptoms,
    String? mood,
    bool clearMood = false,
    String? notes,
    bool clearNotes = false,
  }) =>
      CycleLog(
        id: id,
        startDate: startDate ?? this.startDate,
        endDate: clearEndDate ? null : (endDate ?? this.endDate),
        symptoms: symptoms ?? this.symptoms,
        mood: clearMood ? null : (mood ?? this.mood),
        notes: clearNotes ? null : (notes ?? this.notes),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'symptoms': symptoms,
        'mood': mood,
        'notes': notes,
      };

  factory CycleLog.fromJson(Map<String, dynamic> j) => CycleLog(
        id: j['id'] as String,
        startDate: DateTime.parse(j['startDate'] as String),
        endDate: j['endDate'] == null
            ? null
            : DateTime.parse(j['endDate'] as String),
        symptoms: List<String>.from(j['symptoms'] as List? ?? const []),
        mood: j['mood'] as String?,
        notes: j['notes'] as String?,
      );
}
