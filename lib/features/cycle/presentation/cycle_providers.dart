import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_helpers.dart';
import '../../settings/data/user_settings.dart';
import '../../settings/presentation/settings_provider.dart';
import '../data/cycle_log.dart';
import '../data/cycle_repository.dart';
import '../domain/cycle_calculator_service.dart';

const _uuid = Uuid();

final cycleRepositoryProvider = Provider<CycleRepository>(
  (ref) => CycleRepository(Hive.box<CycleLog>(AppConstants.cycleLogsBox)),
);

final calculatorProvider =
    Provider<CycleCalculatorService>((_) => const CycleCalculatorService());

final todayProvider = Provider<DateTime>((_) => dateOnly(DateTime.now()));

class CycleLogsNotifier extends Notifier<List<CycleLog>> {
  CycleRepository get _repo => ref.read(cycleRepositoryProvider);

  @override
  List<CycleLog> build() => _repo.all();

  void reload() => state = _repo.all();

  Future<void> upsert(CycleLog log) async {
    await _repo.save(log);
    reload();
  }

  Future<void> remove(String id) async {
    await _repo.delete(id);
    reload();
  }

  /// Memulai haid pada [date]; haid sebelumnya yang masih terbuka ditutup otomatis.
  Future<void> startPeriod(DateTime date) async {
    final day = dateOnly(date);
    if (state.any((l) => dateOnly(l.startDate) == day)) return;
    final periodLen = ref.read(settingsProvider).defaultPeriodLength;
    for (final l in state.where((l) => l.endDate == null)) {
      final cap = addDays(l.startDate, periodLen - 1);
      final dayBefore = addDays(day, -1);
      if (!l.startDate.isBefore(day)) continue;
      await _repo.save(l.copyWith(endDate: cap.isBefore(dayBefore) ? cap : dayBefore));
    }
    await _repo.save(CycleLog(id: _uuid.v4(), startDate: day));
    reload();
  }

  Future<void> endPeriod(DateTime date) async {
    final day = dateOnly(date);
    final open = state.where((l) => l.endDate == null && !l.startDate.isAfter(day));
    if (open.isEmpty) return;
    await _repo.save(open.last.copyWith(endDate: day));
    reload();
  }
}

final cycleLogsProvider =
    NotifierProvider<CycleLogsNotifier, List<CycleLog>>(CycleLogsNotifier.new);

class CycleSummary {
  const CycleSummary({
    required this.logs,
    required this.settings,
    required this.today,
    required this.prediction,
    required this.projections,
    required this.status,
    required this.avgCycle,
    required this.avgPeriod,
    required this.openLog,
  });

  final List<CycleLog> logs;
  final UserSettings settings;
  final DateTime today;
  final CyclePrediction? prediction;
  final List<CyclePrediction> projections;
  final CycleStatus status;
  final int avgCycle;
  final int avgPeriod;

  /// Haid yang sedang berlangsung dan belum ditandai selesai.
  final CycleLog? openLog;
}

final cycleSummaryProvider = Provider<CycleSummary>((ref) {
  final logs = ref.watch(cycleLogsProvider);
  final settings = ref.watch(settingsProvider);
  final today = ref.watch(todayProvider);
  final calc = ref.watch(calculatorProvider);

  final last = logs.isEmpty ? null : logs.last;
  final age = last == null ? -1 : daysBetween(last.startDate, today);
  final open = last != null &&
          last.endDate == null &&
          age >= 0 &&
          age < AppConstants.maxOpenPeriodDays
      ? last
      : null;

  return CycleSummary(
    logs: logs,
    settings: settings,
    today: today,
    prediction: calc.predictNext(logs,
        defaultCycleLength: settings.defaultCycleLength,
        defaultPeriodLength: settings.defaultPeriodLength),
    projections: calc.projectCycles(logs,
        defaultCycleLength: settings.defaultCycleLength,
        defaultPeriodLength: settings.defaultPeriodLength),
    status: calc.statusFor(logs, today,
        defaultCycleLength: settings.defaultCycleLength,
        defaultPeriodLength: settings.defaultPeriodLength),
    avgCycle:
        calc.averageCycleLength(logs, defaultLength: settings.defaultCycleLength),
    avgPeriod: calc.averagePeriodLength(logs,
        defaultLength: settings.defaultPeriodLength),
    openLog: open,
  );
});
