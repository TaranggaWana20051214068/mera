import 'package:flutter_test/flutter_test.dart';
import 'package:mera/features/cycle/data/cycle_log.dart';
import 'package:mera/features/insight/data/daily_log_model.dart';
import 'package:mera/features/insight/domain/insight_engine_service.dart';
import 'package:mera/features/insight/domain/insight_models.dart';
import 'package:mera/features/insight/domain/symptom_catalog.dart';

void main() {
  const engine = InsightEngineService();

  test('fase luteal + nyeri payudara menghasilkan insight PMS + referensi', () {
    final r = engine.evaluateDailySymptoms(
      phase: CyclePhase.luteal,
      flow: FlowIntensity.none,
      symptoms: [SymptomIds.breastTenderness],
    );
    expect(r.map((e) => e.id), contains('luteal_pms'));
    expect(r.first.explanation, contains('progesteron'));
    expect(r.first.sourceReference, isNotNull);
  });

  test('aliran deras + kram berat menghasilkan redFlag di urutan pertama', () {
    final r = engine.evaluateDailySymptoms(
      phase: CyclePhase.menstruation,
      flow: FlowIntensity.heavy,
      symptoms: [SymptomIds.severeCramps, SymptomIds.cramps],
    );
    expect(r.first.severity, InsightSeverity.redFlag);
    expect(r.first.showMedicalDisclaimer, isTrue);
    expect(r.length, lessThanOrEqualTo(3));
  });

  test('durasi haid > 8 hari menghasilkan redFlag FIGO', () {
    final r = engine.evaluateDailySymptoms(
      phase: CyclePhase.menstruation,
      flow: FlowIntensity.medium,
      symptoms: [],
      dayOfPeriod: 9,
    );
    expect(r.first.id, 'prolonged_period');
    expect(r.first.severity, InsightSeverity.redFlag);
    expect(r.first.sourceReference, contains('FIGO'));
  });

  test('sakit kepala saat haid menghasilkan insight migrain menstruasi', () {
    final r = engine.evaluateDailySymptoms(
      phase: CyclePhase.menstruation,
      flow: FlowIntensity.light,
      symptoms: [SymptomIds.headache],
    );
    expect(r.map((e) => e.id), contains('menstrual_headache'));
    expect(r.first.explanation, contains('estrogen'));
  });

  test('telat 4 hari + stres tinggi menjelaskan kortisol dan ovulasi', () {
    final r = engine.evaluateLatePeriod(
      daysLate: 4,
      selectedFactors: [LateFactorIds.highStress],
      symptoms: [],
    );
    final text = r.map((e) => e.explanation).join(' ');
    expect(text, contains('kortisol'));
    expect(text, contains('ovulasi'));
  });

  test('telat 15 hari menghasilkan redFlag evaluasi medis', () {
    final r = engine.evaluateLatePeriod(
        daysLate: 15, selectedFactors: [], symptoms: []);
    expect(r.first.severity, InsightSeverity.redFlag);
    expect(r.first.id, 'late_over_two_weeks');
  });

  test('gejala kosong tidak crash dan mengembalikan list kosong', () {
    final r = engine.evaluateDailySymptoms(
      phase: CyclePhase.follicular,
      flow: FlowIntensity.none,
      symptoms: [],
    );
    expect(r, isEmpty);
  });

  test('gejala tanpa aturan khusus memakai fallback info', () {
    final r = engine.evaluateDailySymptoms(
      phase: CyclePhase.follicular,
      flow: FlowIntensity.none,
      symptoms: [SymptomIds.headache],
    );
    expect(r.single.severity, InsightSeverity.info);
    expect(r.single.showMedicalDisclaimer, isFalse);
  });

  test('telat tanpa faktor >= 5 hari menampilkan ringkasan penyebab umum', () {
    final r = engine.evaluateLatePeriod(
        daysLate: 6, selectedFactors: [], symptoms: []);
    expect(r.map((e) => e.id), contains('late_general_causes'));
  });

  test('urutan severity: redFlag, attention, info', () {
    final r = engine.evaluateDailySymptoms(
      phase: CyclePhase.late,
      flow: FlowIntensity.heavy,
      symptoms: [SymptomIds.fatigue, SymptomIds.nausea],
      daysLate: 20,
    );
    final idx = r.map((e) => e.severity.index).toList();
    expect(idx, [...idx]..sort());
  });

  test('pola riwayat: siklus teratur dalam rentang FIGO', () {
    final logs = [
      CycleLog(id: '1', startDate: DateTime(2026, 10, 16)),
      CycleLog(id: '2', startDate: DateTime(2026, 11, 12)), // 27 hari
      CycleLog(id: '3', startDate: DateTime(2026, 12, 11)), // 29 hari
    ];
    final r = engine.evaluateCyclePatterns(cycleLogs: logs, dailyLogs: {});
    expect(r.first.id, 'pattern_cycle_regular');
    expect(r.first.sourceReference, contains('FIGO'));
  });

  test('pola riwayat: siklus variasi >= 10 hari menghasilkan attention', () {
    final logs = [
      CycleLog(id: '1', startDate: DateTime(2026, 9, 1)),
      CycleLog(id: '2', startDate: DateTime(2026, 9, 26)), // 25 hari
      CycleLog(id: '3', startDate: DateTime(2026, 11, 2)), // 37 hari
    ];
    final r = engine.evaluateCyclePatterns(cycleLogs: logs, dailyLogs: {});
    expect(r.first.id, 'pattern_cycle_irregular');
    expect(r.first.severity, InsightSeverity.attention);
  });

  test('pola riwayat: gejala berulang >= 3 kali terdeteksi', () {
    final dailies = {
      '2026-10-16': DailyLog(dateKey: '2026-10-16', symptoms: [SymptomIds.cramps]),
      '2026-11-12': DailyLog(dateKey: '2026-11-12', symptoms: [SymptomIds.cramps]),
      '2026-12-11': DailyLog(dateKey: '2026-12-11', symptoms: [SymptomIds.cramps]),
    };
    final r = engine.evaluateCyclePatterns(
      cycleLogs: const [],
      dailyLogs: dailies,
      todaySymptoms: const [SymptomIds.cramps],
    );
    expect(r.first.id, 'pattern_recurring_symptom');
    expect(r.first.explanation, contains('3 kali'));
  });
}
