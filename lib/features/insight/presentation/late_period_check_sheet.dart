import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_helpers.dart';
import '../../cycle/presentation/cycle_providers.dart';
import '../data/daily_log_model.dart';
import '../domain/insight_models.dart';
import '../domain/symptom_catalog.dart';
import 'insight_provider.dart';
import 'widgets/dynamic_insight_card.dart';

Future<void> showLatePeriodCheckSheet(BuildContext context, int daysLate) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => LatePeriodCheckSheet(daysLate: daysLate),
  );
}

/// Alur cek telat haid: pilih faktor & gejala, lihat analisis, simpan ke DailyLog.
class LatePeriodCheckSheet extends ConsumerStatefulWidget {
  const LatePeriodCheckSheet({super.key, required this.daysLate});
  final int daysLate;

  @override
  ConsumerState<LatePeriodCheckSheet> createState() =>
      _LatePeriodCheckSheetState();
}

class _LatePeriodCheckSheetState extends ConsumerState<LatePeriodCheckSheet> {
  final _factors = <String>{};
  final _symptoms = <String>{};
  List<InsightResult>? _results;

  @override
  void initState() {
    super.initState();
    final today = ref.read(todayProvider);
    final existing = ref.read(dailyLogsProvider)[dateKey(today)];
    _factors.addAll(existing?.lateFactors ?? const []);
    _symptoms.addAll((existing?.symptoms ?? const [])
        .where(SymptomCatalog.lateCheckSymptoms.contains));
  }

  Future<void> _analyze() async {
    final today = ref.read(todayProvider);
    final existing = ref.read(dailyLogsProvider)[dateKey(today)];
    // Pertahankan gejala non-telat-haid yang sudah tercatat hari ini.
    final otherSymptoms = (existing?.symptoms ?? const <String>[])
        .where((s) => !SymptomCatalog.lateCheckSymptoms.contains(s));
    final results = ref.read(insightEngineProvider).evaluateLatePeriod(
          daysLate: widget.daysLate,
          selectedFactors: _factors.toList(),
          symptoms: _symptoms.toList(),
        );
    await ref.read(dailyLogsProvider.notifier).save(DailyLog(
          dateKey: dateKey(today),
          flowIntensity: existing?.flowIntensity ?? 'none',
          symptoms: [...otherSymptoms, ..._symptoms],
          lateFactors: _factors.toList(),
          notes: existing?.notes,
        ));
    if (mounted) setState(() => _results = results);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final results = _results;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Cek Telat Haid', style: text.titleLarge),
            Text('Haidmu terlambat ${widget.daysLate} hari. Tenang, kita cek bersama.',
                style: text.bodyMedium),
            const SizedBox(height: 16),
            if (results == null) ...[
              Text('Apa yang kamu alami belakangan ini?', style: text.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final e in SymptomCatalog.lateFactorLabels.entries)
                    FilterChip(
                      label: Text(e.value),
                      selected: _factors.contains(e.key),
                      onSelected: (v) => setState(
                          () => v ? _factors.add(e.key) : _factors.remove(e.key)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Gejala tambahan', style: text.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final id in SymptomCatalog.lateCheckSymptoms)
                    FilterChip(
                      label: Text(SymptomCatalog.symptomLabel(id)),
                      selected: _symptoms.contains(id),
                      onSelected: (v) => setState(
                          () => v ? _symptoms.add(id) : _symptoms.remove(id)),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                    onPressed: _analyze, child: const Text('Lihat Analisis')),
              ),
            ] else ...[
              DynamicInsightCard(insights: results),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => setState(() => _results = null),
                  child: const Text('Ubah Jawaban'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Selesai'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
