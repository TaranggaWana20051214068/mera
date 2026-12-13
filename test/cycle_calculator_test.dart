import 'package:flutter_test/flutter_test.dart';
import 'package:mera/core/utils/date_helpers.dart';
import 'package:mera/features/cycle/data/cycle_log.dart';
import 'package:mera/features/cycle/domain/cycle_calculator_service.dart';
import 'package:mera/features/insight/domain/insight_models.dart';

CycleLog log(DateTime start, {DateTime? end}) =>
    CycleLog(id: start.toIso8601String(), startDate: start, endDate: end);

/// Membuat log dengan jarak antar siklus [gaps] dimulai dari [first].
List<CycleLog> logsFromGaps(DateTime first, List<int> gaps) {
  final result = [log(first)];
  var cur = first;
  for (final g in gaps) {
    cur = addDays(cur, g);
    result.add(log(cur));
  }
  return result;
}

void main() {
  const calc = CycleCalculatorService();
  // Mulai 1 Jan, 29 Jan, 26 Feb (haid terakhir selesai 2 Mar).
  final base = logsFromGaps(DateTime(2025, 1, 1), [28, 28]);
  final regular = [
    ...base.take(2),
    log(base.last.startDate, end: DateTime(2025, 3, 2)),
  ];

  test('rata-rata memakai default jika data < 2 siklus', () {
    expect(calc.averageCycleLength([], defaultLength: 30), 30);
    expect(
        calc.averageCycleLength([log(DateTime(2025, 1, 1))], defaultLength: 30),
        30);
  });

  test('rata-rata jarak antar tanggal mulai', () {
    final logs = logsFromGaps(DateTime(2025, 1, 1), [30, 32]);
    expect(calc.averageCycleLength(logs, defaultLength: 28), 31);
  });

  test('hanya 6 siklus terakhir yang dipakai', () {
    final logs = logsFromGaps(DateTime(2024, 1, 1), [40, 28, 28, 28, 28, 28, 28]);
    expect(calc.averageCycleLength(logs, defaultLength: 99), 28);
  });

  test('prediksi haid, ovulasi, dan masa subur', () {
    final p = calc.predictNext(regular,
        defaultCycleLength: 28, defaultPeriodLength: 5)!;
    expect(p.nextPeriod, DateTime(2025, 3, 26));
    expect(p.ovulation, DateTime(2025, 3, 12));
    expect(p.fertileStart, DateTime(2025, 3, 7));
    expect(p.fertileEnd, DateTime(2025, 3, 13));
  });

  test('status: sedang haid hari ke-2', () {
    final s = calc.statusFor(regular, DateTime(2025, 2, 27),
        defaultCycleLength: 28, defaultPeriodLength: 5);
    expect(s.type, CycleStatusType.menstruating);
    expect(s.dayOfPeriod, 2);
    expect(s.phase, CyclePhase.menstruation);
  });

  test('status: masa subur', () {
    final s = calc.statusFor(regular, DateTime(2025, 3, 9),
        defaultCycleLength: 28, defaultPeriodLength: 5);
    expect(s.type, CycleStatusType.fertile);
  });

  test('status: menjelang haid H-4', () {
    final s = calc.statusFor(regular, DateTime(2025, 3, 22),
        defaultCycleLength: 28, defaultPeriodLength: 5);
    expect(s.type, CycleStatusType.upcoming);
    expect(s.daysUntilNextPeriod, 4);
    expect(s.phase, CyclePhase.luteal);
  });

  test('status: fase normal', () {
    final s = calc.statusFor(regular, DateTime(2025, 3, 3),
        defaultCycleLength: 28, defaultPeriodLength: 5);
    expect(s.type, CycleStatusType.normal);
  });

  test('status: telat 3 hari', () {
    final s = calc.statusFor(regular, DateTime(2025, 3, 29),
        defaultCycleLength: 28, defaultPeriodLength: 5);
    expect(s.type, CycleStatusType.late);
    expect(s.daysLate, 3);
    expect(s.phase, CyclePhase.late);
  });

  test('status: tanpa data', () {
    final s = calc.statusFor([], DateTime(2025, 3, 3),
        defaultCycleLength: 28, defaultPeriodLength: 5);
    expect(s.type, CycleStatusType.noData);
  });

  test('rata-rata durasi haid dari log selesai', () {
    final logs = [
      log(DateTime(2025, 1, 1), end: DateTime(2025, 1, 5)),
      log(DateTime(2025, 1, 29), end: DateTime(2025, 2, 2)),
    ];
    expect(calc.averagePeriodLength(logs, defaultLength: 7), 5);
  });
}
