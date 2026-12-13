import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/mera_theme.dart';
import '../../../core/utils/date_helpers.dart';
import '../../cycle/data/cycle_log.dart';
import '../../cycle/presentation/cycle_edit_sheet.dart';
import '../../cycle/presentation/cycle_providers.dart';

class _CycleLength {
  const _CycleLength(this.start, this.days);
  final DateTime start;
  final int days;
}

class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(cycleSummaryProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final logs = s.logs; // menaik

    final lengths = <_CycleLength>[
      for (var i = 1; i < logs.length; i++)
        _CycleLength(
          logs[i - 1].startDate,
          daysBetween(logs[i - 1].startDate, logs[i].startDate),
        ),
    ];
    final recent =
        lengths.length > 6 ? lengths.sublist(lengths.length - 6) : lengths;

    return Scaffold(
      appBar: AppBar(title: const Text('Statistik')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showCycleEditSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Riwayat'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
        children: [
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.loop_rounded,
                  color: MeraColors.ovulation,
                  label: 'Rata-rata siklus',
                  value: '${s.avgCycle} hari',
                  hint: lengths.length >= 2
                      ? 'Dari ${recent.length} siklus terakhir'
                      : 'Menggunakan default',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.water_drop_rounded,
                  color: MeraColors.periodActual,
                  label: 'Rata-rata haid',
                  value: '${s.avgPeriod} hari',
                  hint: 'Durasi per siklus',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Tren 6 Siklus Terakhir',
                          style: text.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (recent.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: MeraColors.ovulation.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Rata-rata ${s.avgCycle} hr',
                            style: text.labelSmall?.copyWith(
                              color: MeraColors.ovulation,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (recent.isEmpty)
                    Text(
                      'Grafik tren akan muncul setelah kamu mencatat minimal 2 awal haid.',
                      style: text.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    )
                  else
                    SizedBox(
                      height: 210,
                      child: _LengthChart(data: recent, average: s.avgCycle),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                'Riwayat Siklus',
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                '${logs.length} catatan',
                style: text.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (logs.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Belum ada riwayat haid. Tekan tombol "Tambah Riwayat" di bawah untuk mulai mencatat.',
                  style: text.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            )
          else
            for (var i = logs.length - 1; i >= 0; i--)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _HistoryTile(
                  log: logs[i],
                  cycleLength: i + 1 < logs.length
                      ? daysBetween(logs[i].startDate, logs[i + 1].startDate)
                      : null,
                ),
              ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.hint,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 12),
            Text(label,
                style: text.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 2),
            Text(
              value,
              style: text.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(hint,
                style:
                    text.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _LengthChart extends StatelessWidget {
  const _LengthChart({required this.data, required this.average});
  final List<_CycleLength> data;
  final int average;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxLen = data.map((e) => e.days).reduce((a, b) => a > b ? a : b);
    final maxY = ((maxLen > average ? maxLen : average) + 8).toDouble();

    return BarChart(
      BarChartData(
        maxY: maxY,
        minY: 0,
        barTouchData: BarTouchData(
          enabled: false,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => Colors.transparent,
            tooltipPadding: EdgeInsets.zero,
            tooltipMargin: 6,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final item = data[group.x];
              return BarTooltipItem(
                '${item.days}',
                TextStyle(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: scheme.outlineVariant.withValues(alpha: 0.3),
            strokeWidth: 1,
            dashArray: [4, 4],
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (v, meta) => Text(
                '${v.toInt()}',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= data.length) return const SizedBox.shrink();
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    DateFormat('MMM', 'id_ID').format(data[i].start),
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                );
              },
            ),
          ),
        ),
        extraLinesData: ExtraLinesData(horizontalLines: [
          HorizontalLine(
            y: average.toDouble(),
            color: MeraColors.ovulation,
            strokeWidth: 1.5,
            dashArray: [6, 4],
          ),
        ]),
        barGroups: [
          for (var i = 0; i < data.length; i++)
            BarChartGroupData(
              x: i,
              showingTooltipIndicators: const [0],
              barRods: [
                BarChartRodData(
                  toY: data[i].days.toDouble(),
                  width: 24,
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      MeraColors.periodActual,
                      scheme.primary,
                    ],
                  ),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(8)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _HistoryTile extends ConsumerWidget {
  const _HistoryTile({required this.log, required this.cycleLength});
  final CycleLog log;
  final int? cycleLength;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus riwayat siklus ini?'),
        content: Text(
            'Siklus mulai ${formatLong(log.startDate)} akan dihapus permanen.'),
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
    if (ok == true) await ref.read(cycleLogsProvider.notifier).remove(log.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final end = log.endDate;
    final range = end == null
        ? '${formatLong(log.startDate)} – berlangsung'
        : '${formatShort(log.startDate)} – ${formatLong(end)}';
    final badges = <String>[
      if (end != null) 'Haid ${daysBetween(log.startDate, end) + 1} hr',
      if (cycleLength != null) 'Siklus $cycleLength hr',
      if (end == null) 'Sedang berlangsung',
    ];

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => showCycleEditSheet(context, log: log),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: MeraColors.periodActual.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.water_drop_rounded,
                    color: MeraColors.periodActual, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      range,
                      style: text.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (badges.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final b in badges)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                b,
                                style: text.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ubah',
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: () => showCycleEditSheet(context, log: log),
              ),
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                onPressed: () => _confirmDelete(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
