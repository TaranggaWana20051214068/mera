import 'package:hive_ce/hive.dart';

part 'daily_log_model.g.dart';

@HiveType(typeId: 2)
class DailyLog {
  DailyLog({
    required this.dateKey,
    this.flowIntensity = 'none',
    this.symptoms = const [],
    this.lateFactors = const [],
    this.notes,
  });

  @HiveField(0)
  final String dateKey;
  @HiveField(1)
  final String flowIntensity;
  @HiveField(2)
  final List<String> symptoms;
  @HiveField(3)
  final List<String> lateFactors;
  @HiveField(4)
  final String? notes;

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'flowIntensity': flowIntensity,
        'symptoms': symptoms,
        'lateFactors': lateFactors,
        'notes': notes,
      };

  factory DailyLog.fromJson(Map<String, dynamic> j) => DailyLog(
        dateKey: j['dateKey'] as String,
        flowIntensity: (j['flowIntensity'] as String?) ?? 'none',
        symptoms: List<String>.from(j['symptoms'] as List? ?? const []),
        lateFactors: List<String>.from(j['lateFactors'] as List? ?? const []),
        notes: j['notes'] as String?,
      );
}
