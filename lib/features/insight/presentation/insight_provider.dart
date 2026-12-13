import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_helpers.dart';
import '../../cycle/presentation/cycle_providers.dart';
import '../data/daily_log_model.dart';
import '../data/daily_log_repository.dart';
import '../domain/insight_engine_service.dart';
import '../domain/insight_models.dart';

final dailyLogRepositoryProvider = Provider<DailyLogRepository>(
  (ref) => DailyLogRepository(Hive.box<DailyLog>(AppConstants.dailyLogsBox)),
);

final insightEngineProvider =
    Provider<InsightEngineService>((_) => const InsightEngineService());

class DailyLogsNotifier extends Notifier<Map<String, DailyLog>> {
  DailyLogRepository get _repo => ref.read(dailyLogRepositoryProvider);

  @override
  Map<String, DailyLog> build() => _repo.all();

  void reload() => state = _repo.all();

  Future<void> save(DailyLog log) async {
    await _repo.save(log);
    reload();
  }
}

final dailyLogsProvider =
    NotifierProvider<DailyLogsNotifier, Map<String, DailyLog>>(
        DailyLogsNotifier.new);

final todayLogProvider = Provider<DailyLog?>((ref) {
  final today = ref.watch(todayProvider);
  return ref.watch(dailyLogsProvider)[dateKey(today)];
});

FlowIntensity flowFromName(String name) => FlowIntensity.values
    .firstWhere((f) => f.name == name, orElse: () => FlowIntensity.none);

/// Insight harian berdasarkan gejala/aliran hari ini atau red flag durasi/telat.
final dailyInsightsProvider = Provider<List<InsightResult>>((ref) {
  final log = ref.watch(todayLogProvider);
  final status = ref.watch(cycleSummaryProvider).status;
  final flow = log == null ? FlowIntensity.none : flowFromName(log.flowIntensity);
  final symptoms = log?.symptoms ?? const <String>[];

  final hasDailyInput = symptoms.isNotEmpty || flow != FlowIntensity.none;
  final hasCycleRedFlag = status.daysLate >= 14 || status.dayOfPeriod > 8;
  if (!hasDailyInput && !hasCycleRedFlag) return const [];

  return ref.watch(insightEngineProvider).evaluateDailySymptoms(
        phase: status.phase,
        flow: flow,
        symptoms: symptoms,
        daysLate: status.daysLate,
        dayOfPeriod: status.dayOfPeriod,
      );
});

/// Insight pola personal dari riwayat siklus & gejala pengguna (offline).
final cyclePatternInsightsProvider = Provider<List<InsightResult>>((ref) {
  final summary = ref.watch(cycleSummaryProvider);
  final dailyLogs = ref.watch(dailyLogsProvider);
  final todayLog = ref.watch(todayLogProvider);
  return ref.watch(insightEngineProvider).evaluateCyclePatterns(
        cycleLogs: summary.logs,
        dailyLogs: dailyLogs,
        todaySymptoms: todayLog?.symptoms ?? const [],
      );
});
