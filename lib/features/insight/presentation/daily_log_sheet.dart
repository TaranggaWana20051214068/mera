import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/mera_theme.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/mera_sheet_widgets.dart';
import '../data/daily_log_model.dart';
import '../domain/insight_models.dart';
import '../domain/symptom_catalog.dart';
import 'insight_provider.dart';

/// Sheet pencatatan aliran & gejala harian untuk [date].
Future<void> showDailyLogSheet(BuildContext context, DateTime date) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    builder: (_) => DailyLogSheet(date: date),
  );
}

String flowLabel(FlowIntensity f) => switch (f) {
      FlowIntensity.none => 'Tidak',
      FlowIntensity.light => 'Ringan',
      FlowIntensity.medium => 'Sedang',
      FlowIntensity.heavy => 'Deras',
    };

class DailyLogSheet extends ConsumerStatefulWidget {
  const DailyLogSheet({super.key, required this.date});
  final DateTime date;

  @override
  ConsumerState<DailyLogSheet> createState() => _DailyLogSheetState();
}

class _DailyLogSheetState extends ConsumerState<DailyLogSheet> {
  late FlowIntensity _flow;
  late Set<String> _symptoms;
  late final TextEditingController _notes;
  DailyLog? _existing;

  @override
  void initState() {
    super.initState();
    _existing = ref.read(dailyLogsProvider)[dateKey(widget.date)];
    _flow = flowFromName(_existing?.flowIntensity ?? 'none');
    _symptoms = {...?_existing?.symptoms};
    _notes = TextEditingController(text: _existing?.notes ?? '');
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final notes = _notes.text.trim();
    await ref.read(dailyLogsProvider.notifier).save(DailyLog(
          dateKey: dateKey(widget.date),
          flowIntensity: _flow.name,
          symptoms: _symptoms.toList(),
          lateFactors: _existing?.lateFactors ?? const [],
          notes: notes.isEmpty ? null : notes,
        ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return MeraModalShell(
      title: 'Catat Gejala',
      subtitle: formatLong(widget.date),
      onSave: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MeraSectionTitle('Aliran Darah'),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < FlowIntensity.values.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _FlowOptionCard(
                    intensity: FlowIntensity.values[i],
                    selected: _flow == FlowIntensity.values[i],
                    onTap: () =>
                        setState(() => _flow = FlowIntensity.values[i]),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          const MeraSectionTitle('Gejala'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in SymptomCatalog.symptomLabels.entries)
                MeraPillChip(
                  label: e.value,
                  icon: symptomIcon(e.key),
                  selected: _symptoms.contains(e.key),
                  onTap: () => setState(() => _symptoms.contains(e.key)
                      ? _symptoms.remove(e.key)
                      : _symptoms.add(e.key)),
                ),
            ],
          ),
          const SizedBox(height: 20),
          const MeraSectionTitle('Catatan (opsional)'),
          const SizedBox(height: 10),
          MeraNotesField(controller: _notes),
        ],
      ),
    );
  }
}

class _FlowOptionCard extends StatelessWidget {
  const _FlowOptionCard({
    required this.intensity,
    required this.selected,
    required this.onTap,
  });

  final FlowIntensity intensity;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    final dropColor = intensity == FlowIntensity.none
        ? fg
        : (selected ? MeraColors.periodActual : fg);

    final Widget iconWidget = switch (intensity) {
      FlowIntensity.none => Icon(
          Icons.do_not_disturb_alt_rounded,
          size: 18,
          color: fg,
        ),
      FlowIntensity.light => Icon(
          Icons.water_drop_rounded,
          size: 18,
          color: dropColor,
        ),
      FlowIntensity.medium => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.water_drop_rounded, size: 15, color: dropColor),
            Icon(Icons.water_drop_rounded, size: 15, color: dropColor),
          ],
        ),
      FlowIntensity.heavy => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.water_drop_rounded, size: 13, color: dropColor),
            Icon(Icons.water_drop_rounded, size: 13, color: dropColor),
            Icon(Icons.water_drop_rounded, size: 13, color: dropColor),
          ],
        ),
    };

    return Material(
      color: selected ? scheme.primaryContainer : scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: selected
            ? BorderSide(color: scheme.primary, width: 1.5)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 20, child: Center(child: iconWidget)),
              const SizedBox(height: 6),
              Text(
                flowLabel(intensity),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
