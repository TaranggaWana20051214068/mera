enum CyclePhase { menstruation, follicular, ovulation, luteal, late }

enum FlowIntensity { none, light, medium, heavy }

/// Urutan deklarasi = urutan prioritas tampilan (redFlag paling atas).
enum InsightSeverity { redFlag, attention, info }

class InsightResult {
  InsightResult({
    required this.id,
    required this.title,
    required this.explanation,
    required this.actionableTips,
    required this.severity,
    this.sourceReference,
    bool? showMedicalDisclaimer,
  }) : showMedicalDisclaimer =
            showMedicalDisclaimer ?? severity != InsightSeverity.info;

  final String id;
  final String title;
  final String explanation;
  final List<String> actionableTips;
  final InsightSeverity severity;

  /// Referensi pedoman/literatur medis singkat (mis. ACOG, FIGO, WHO).
  final String? sourceReference;
  final bool showMedicalDisclaimer;
}
