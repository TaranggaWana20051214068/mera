import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/mera_sheet_widgets.dart';
import '../../insight/domain/symptom_catalog.dart';
import '../data/cycle_log.dart';
import 'cycle_providers.dart';

/// Sheet tambah/ubah/hapus log siklus. [log] null = log baru.
Future<void> showCycleEditSheet(BuildContext context,
    {CycleLog? log, DateTime? initialStart}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    builder: (_) => CycleEditSheet(log: log, initialStart: initialStart),
  );
}

class CycleEditSheet extends ConsumerStatefulWidget {
  const CycleEditSheet({super.key, this.log, this.initialStart});
  final CycleLog? log;
  final DateTime? initialStart;

  @override
  ConsumerState<CycleEditSheet> createState() => _CycleEditSheetState();
}

class _CycleEditSheetState extends ConsumerState<CycleEditSheet> {
  late DateTime _start;
  DateTime? _end;
  late Set<String> _symptoms;
  String? _mood;
  late final TextEditingController _notes;
  String? _error;

  @override
  void initState() {
    super.initState();
    final l = widget.log;
    _start = dateOnly(l?.startDate ?? widget.initialStart ?? DateTime.now());
    _end = l?.endDate == null ? null : dateOnly(l!.endDate!);
    _symptoms = {...?l?.symptoms};
    _mood = l?.mood;
    _notes = TextEditingController(text: l?.notes ?? '');
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pick(bool isStart) async {
    final now = dateOnly(DateTime.now());
    final initial = isStart ? _start : (_end ?? _start);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked == null) return;
    setState(() {
      _error = null;
      if (isStart) {
        _start = dateOnly(picked);
      } else {
        _end = dateOnly(picked);
      }
    });
  }

  Future<void> _save() async {
    if (_end != null && _end!.isBefore(_start)) {
      setState(
          () => _error = 'Tanggal selesai tidak boleh sebelum tanggal mulai.');
      return;
    }
    final notes = _notes.text.trim();
    final log = CycleLog(
      id: widget.log?.id ?? const Uuid().v4(),
      startDate: _start,
      endDate: _end,
      symptoms: _symptoms.toList(),
      mood: _mood,
      notes: notes.isEmpty ? null : notes,
    );
    await ref.read(cycleLogsProvider.notifier).upsert(log);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus riwayat siklus ini?'),
        content: const Text('Data siklus ini akan dihapus secara permanen.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal')),
          FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(c).colorScheme.error,
                foregroundColor: Theme.of(c).colorScheme.onError,
              ),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(cycleLogsProvider.notifier).remove(widget.log!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return MeraModalShell(
      title: widget.log == null ? 'Tambah Riwayat Haid' : 'Ubah Riwayat Haid',
      subtitle: widget.log == null
          ? 'Catat rentang tanggal dan kondisimu'
          : 'Mulai ${formatLong(widget.log!.startDate)}',
      headerAction: widget.log == null
          ? null
          : IconButton(
              tooltip: 'Hapus riwayat',
              style: IconButton.styleFrom(
                backgroundColor: scheme.errorContainer.withValues(alpha: 0.7),
                foregroundColor: scheme.onErrorContainer,
                minimumSize: const Size(36, 36),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
              onPressed: _delete,
            ),
      onSave: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MeraSectionTitle('Rentang Tanggal'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _DateInputCard(
                  label: 'Tanggal Mulai',
                  value: formatShort(_start),
                  icon: Icons.calendar_today_rounded,
                  onTap: () => _pick(true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DateInputCard(
                  label: 'Tanggal Selesai',
                  value: _end == null ? 'Belum selesai' : formatShort(_end!),
                  isPlaceholder: _end == null,
                  icon: Icons.event_available_rounded,
                  onTap: () => _pick(false),
                ),
              ),
            ],
          ),
          if (_end != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => setState(() => _end = null),
                icon: const Icon(Icons.close_rounded, size: 16),
                label: const Text('Kosongkan tanggal selesai'),
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _error!,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: scheme.error),
              ),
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
          const MeraSectionTitle('Suasana Hati'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in AppConstants.moods)
                MeraPillChip(
                  label: m,
                  icon: moodIcon(m),
                  selected: _mood == m,
                  onTap: () => setState(() => _mood = _mood == m ? null : m),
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

class _DateInputCard extends StatelessWidget {
  const _DateInputCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.isPlaceholder = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  final bool isPlaceholder;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: text.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isPlaceholder
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, size: 18, color: scheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}
