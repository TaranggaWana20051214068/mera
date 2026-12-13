import 'dart:math' as math;

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_helpers.dart';
import '../../insight/domain/insight_models.dart';
import '../data/cycle_log.dart';

class CyclePrediction {
  const CyclePrediction({
    required this.lastStart,
    required this.cycleLength,
    required this.periodLength,
    required this.nextPeriod,
    required this.ovulation,
    required this.fertileStart,
    required this.fertileEnd,
  });

  final DateTime lastStart;
  final int cycleLength;
  final int periodLength;
  final DateTime nextPeriod;
  final DateTime ovulation;
  final DateTime fertileStart;
  final DateTime fertileEnd;

  DateTime get nextPeriodEnd => addDays(nextPeriod, periodLength - 1);
}

enum CycleStatusType { noData, menstruating, fertile, upcoming, late, normal }

class CycleStatus {
  const CycleStatus({
    required this.type,
    required this.phase,
    this.dayOfPeriod = 0,
    this.daysUntilNextPeriod = 0,
    this.daysLate = 0,
  });

  final CycleStatusType type;
  final CyclePhase phase;
  final int dayOfPeriod;
  final int daysUntilNextPeriod;
  final int daysLate;
}

/// Kalkulasi siklus. Dart murni agar mudah diuji.
class CycleCalculatorService {
  const CycleCalculatorService();

  static const maxIntervals = 6;

  List<CycleLog> _sorted(List<CycleLog> logs) =>
      List.of(logs)..sort((a, b) => a.startDate.compareTo(b.startDate));

  /// Rata-rata jarak antar tanggal mulai dari maksimal 6 siklus terakhir.
  /// Jika data kurang dari 2 log haid, pakai [defaultLength].
  int averageCycleLength(List<CycleLog> logs, {required int defaultLength}) {
    final s = _sorted(logs);
    if (s.length < 2) return defaultLength;
    final recent =
        s.length > maxIntervals + 1 ? s.sublist(s.length - maxIntervals - 1) : s;
    var total = 0;
    for (var i = 1; i < recent.length; i++) {
      total += daysBetween(recent[i - 1].startDate, recent[i].startDate);
    }
    return math.max(1, (total / (recent.length - 1)).round());
  }

  /// Rata-rata durasi haid dari log yang sudah selesai (maks. 6 terakhir).
  int averagePeriodLength(List<CycleLog> logs, {required int defaultLength}) {
    final done = _sorted(logs).where((l) => l.endDate != null).toList();
    if (done.isEmpty) return defaultLength;
    final recent =
        done.length > maxIntervals ? done.sublist(done.length - maxIntervals) : done;
    final total = recent
        .map((l) => daysBetween(l.startDate, l.endDate!) + 1)
        .reduce((a, b) => a + b);
    return math.max(1, (total / recent.length).round());
  }

  CyclePrediction _build(DateTime lastStart, int cycleLength, int periodLength) {
    final next = addDays(lastStart, cycleLength);
    final ovulation = addDays(next, -AppConstants.lutealPhaseLength);
    return CyclePrediction(
      lastStart: lastStart,
      cycleLength: cycleLength,
      periodLength: periodLength,
      nextPeriod: next,
      ovulation: ovulation,
      fertileStart: addDays(ovulation, -5),
      fertileEnd: addDays(ovulation, 1),
    );
  }

  CyclePrediction? predictNext(
    List<CycleLog> logs, {
    required int defaultCycleLength,
    required int defaultPeriodLength,
  }) {
    if (logs.isEmpty) return null;
    final last = dateOnly(_sorted(logs).last.startDate);
    return _build(
      last,
      averageCycleLength(logs, defaultLength: defaultCycleLength),
      averagePeriodLength(logs, defaultLength: defaultPeriodLength),
    );
  }

  /// Prediksi [count] siklus ke depan (siklus pertama = haid berikutnya).
  List<CyclePrediction> projectCycles(
    List<CycleLog> logs, {
    required int defaultCycleLength,
    required int defaultPeriodLength,
    int count = 3,
  }) {
    final first = predictNext(
      logs,
      defaultCycleLength: defaultCycleLength,
      defaultPeriodLength: defaultPeriodLength,
    );
    if (first == null) return const [];
    return [
      for (var i = 0; i < count; i++)
        _build(addDays(first.lastStart, first.cycleLength * i),
            first.cycleLength, first.periodLength),
    ];
  }

  CycleStatus statusFor(
    List<CycleLog> logs,
    DateTime today, {
    required int defaultCycleLength,
    required int defaultPeriodLength,
  }) {
    if (logs.isEmpty) {
      return const CycleStatus(
          type: CycleStatusType.noData, phase: CyclePhase.follicular);
    }
    final now = dateOnly(today);
    final last = _sorted(logs).last;
    final dayNum = daysBetween(last.startDate, now) + 1;

    if (dayNum >= 1) {
      final end = last.endDate;
      final ongoing = end != null
          ? !now.isAfter(dateOnly(end))
          : dayNum <= AppConstants.maxOpenPeriodDays;
      if (ongoing) {
        return CycleStatus(
          type: CycleStatusType.menstruating,
          phase: CyclePhase.menstruation,
          dayOfPeriod: dayNum,
        );
      }
    }

    final p = predictNext(
      logs,
      defaultCycleLength: defaultCycleLength,
      defaultPeriodLength: defaultPeriodLength,
    )!;
    final daysUntil = daysBetween(now, p.nextPeriod);

    if (daysUntil < 0) {
      return CycleStatus(
        type: CycleStatusType.late,
        phase: CyclePhase.late,
        daysLate: -daysUntil,
      );
    }

    final fromOvulation = daysBetween(p.ovulation, now);
    final phase = fromOvulation.abs() <= 1
        ? CyclePhase.ovulation
        : fromOvulation > 1
            ? CyclePhase.luteal
            : CyclePhase.follicular;

    final inFertile = !now.isBefore(p.fertileStart) && !now.isAfter(p.fertileEnd);
    final type = inFertile
        ? CycleStatusType.fertile
        : daysUntil <= AppConstants.upcomingWindowDays
            ? CycleStatusType.upcoming
            : CycleStatusType.normal;

    return CycleStatus(
      type: type,
      phase: phase,
      daysUntilNextPeriod: daysUntil,
    );
  }
}
