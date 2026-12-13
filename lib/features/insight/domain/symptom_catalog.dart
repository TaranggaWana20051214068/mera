class SymptomIds {
  static const cramps = 'cramps';
  static const severeCramps = 'severe_cramps';
  static const breastTenderness = 'breast_tenderness';
  static const fatigue = 'fatigue';
  static const headache = 'headache';
  static const moodSwing = 'mood_swing';
  static const bloating = 'bloating';
  static const spotting = 'spotting';
  static const nausea = 'nausea';
  static const acne = 'acne';
}

class LateFactorIds {
  static const highStress = 'high_stress';
  static const poorSleep = 'poor_sleep';
  static const weightChange = 'weight_change';
  static const heavyExercise = 'heavy_exercise';
  static const illnessOrMeds = 'illness_or_meds';
  static const travelOrRoutineChange = 'travel_or_routine_change';
}

class SymptomCatalog {
  static const symptomLabels = <String, String>{
    SymptomIds.cramps: 'Kram',
    SymptomIds.severeCramps: 'Kram berat',
    SymptomIds.breastTenderness: 'Nyeri payudara',
    SymptomIds.fatigue: 'Lelah',
    SymptomIds.headache: 'Sakit kepala',
    SymptomIds.moodSwing: 'Mood swing',
    SymptomIds.bloating: 'Kembung',
    SymptomIds.spotting: 'Bercak darah',
    SymptomIds.nausea: 'Mual',
    SymptomIds.acne: 'Jerawat',
  };

  static const lateFactorLabels = <String, String>{
    LateFactorIds.highStress: 'Stres tinggi',
    LateFactorIds.poorSleep: 'Kurang tidur',
    LateFactorIds.weightChange: 'Berat badan berubah',
    LateFactorIds.heavyExercise: 'Olahraga berat',
    LateFactorIds.illnessOrMeds: 'Sakit / minum obat',
    LateFactorIds.travelOrRoutineChange: 'Bepergian / rutinitas berubah',
  };

  /// Gejala yang relevan ditanyakan pada alur cek telat haid.
  static const lateCheckSymptoms = <String>[
    SymptomIds.breastTenderness,
    SymptomIds.nausea,
    SymptomIds.spotting,
    SymptomIds.cramps,
    SymptomIds.fatigue,
    SymptomIds.bloating,
  ];

  static String symptomLabel(String id) => symptomLabels[id] ?? id;
  static String lateFactorLabel(String id) => lateFactorLabels[id] ?? id;
}
