import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/theme/mera_theme.dart';
import '../../../core/utils/date_helpers.dart';
import '../../cycle/data/cycle_log.dart';
import '../../cycle/presentation/cycle_edit_sheet.dart';
import '../../cycle/presentation/cycle_providers.dart';
import '../../insight/domain/symptom_catalog.dart';
import '../../insight/presentation/daily_log_sheet.dart';
import '../../insight/presentation/insight_provider.dart';
import 'calendar_providers.dart';

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  DateTime _focused = DateTime.now();
  DateTime _selected = dateOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final marks = ref.watch(calendarMarksProvider);
    final dailyLogs = ref.watch(dailyLogsProvider);
    final today = ref.watch(todayProvider);
    final scheme = Theme.of(context).colorScheme;

    Widget cell(
      DateTime day, {
      bool isToday = false,
      bool isSelected = false,
      bool outside = false,
    }) {
      final d = dateOnly(day);
      final log = dailyLogs[dateKey(d)];
      final hasLog = log != null &&
          (log.symptoms.isNotEmpty || log.flowIntensity != 'none');
      final textColor =
          outside ? scheme.onSurface.withValues(alpha: 0.32) : scheme.onSurface;
      return _DayCell(
        label: '${day.day}',
        textColor: textColor,
        actual: marks.actual.contains(d),
        predicted: marks.predicted.contains(d),
        ovulation: marks.ovulation.contains(d),
        fertile: marks.fertile.contains(d),
        hasLog: hasLog,
        isToday: isToday,
        isSelected: isSelected,
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Kalender')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
              child: TableCalendar<void>(
                locale: 'id_ID',
                firstDay: DateTime.utc(2000, 1, 1),
                lastDay: DateTime.utc(2100, 12, 31),
                focusedDay: _focused,
                startingDayOfWeek: StartingDayOfWeek.monday,
                availableCalendarFormats: const {CalendarFormat.month: 'Bulan'},
                selectedDayPredicate: (d) => isSameDay(d, _selected),
                onPageChanged: (d) => _focused = d,
                onDaySelected: (selected, focused) {
                  setState(() {
                    _selected = dateOnly(selected);
                    _focused = focused;
                  });
                },
                headerStyle: HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: Theme.of(context)
                      .textTheme
                      .titleMedium!
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                calendarBuilders: CalendarBuilders(
                  defaultBuilder: (c, day, _) => cell(day),
                  todayBuilder: (c, day, _) => cell(day, isToday: true),
                  selectedBuilder: (c, day, _) => cell(day,
                      isSelected: true, isToday: isSameDay(day, today)),
                  outsideBuilder: (c, day, _) => cell(day, outside: true),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const _Legend(),
          const SizedBox(height: 16),
          _SelectedDayCard(
            day: _selected,
            onEditSymptoms: () => showDailyLogSheet(context, _selected),
            onEditCycle: (log) => showCycleEditSheet(context, log: log),
            onMarkStart: () =>
                showCycleEditSheet(context, initialStart: _selected),
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.label,
    required this.textColor,
    required this.actual,
    required this.predicted,
    required this.ovulation,
    required this.fertile,
    required this.hasLog,
    required this.isToday,
    required this.isSelected,
  });

  final String label;
  final Color textColor;
  final bool actual, predicted, ovulation, fertile, hasLog, isToday, isSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color? fill;
    Color fg = textColor;
    Color? subtleBorder;

    if (actual) {
      fill = MeraColors.periodActual;
      fg = Colors.white;
    } else if (ovulation) {
      fill = MeraColors.ovulation;
      fg = Colors.white;
    } else if (fertile) {
      if (isDark) {
        fill = const Color(0xFF5DA39C).withValues(alpha: 0.48);
        subtleBorder = const Color(0xFF7BC4BC).withValues(alpha: 0.75);
        fg = Colors.white;
      } else {
        fill = MeraColors.fertile.withValues(alpha: 0.24);
      }
    }

    final dotColor = (actual || ovulation || (fertile && isDark))
        ? Colors.white
        : scheme.primary;

    Widget circle = Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: isSelected
            ? Border.all(color: scheme.primary, width: 2.5)
            : isToday
                ? Border.all(color: scheme.onSurface, width: 1.5)
                : subtleBorder != null
                    ? Border.all(color: subtleBorder, width: 1.2)
                    : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 13.5,
              height: 1.1,
              fontWeight:
                  isToday || isSelected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
          if (hasLog) ...[
            const SizedBox(height: 2),
            Container(
              width: 4.5,
              height: 4.5,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ],
      ),
    );

    if (predicted && !actual) {
      circle = CustomPaint(
        foregroundPainter: _DashedCirclePainter(
            MeraColors.periodActual.withValues(alpha: 0.78)),
        child: circle,
      );
    }
    return Center(child: circle);
  }
}

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final rect = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
    const dashes = 14;
    const sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => old.color != color;
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme.labelMedium;
    Widget item(Widget marker, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [marker, const SizedBox(width: 6), Text(label, style: text)],
        );
    Widget dot(Color c, {Color? border}) => Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: c,
            shape: BoxShape.circle,
            border: border == null ? null : Border.all(color: border, width: 1),
          ),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Wrap(
          spacing: 16,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            item(dot(MeraColors.periodActual), 'Haid'),
            item(
              SizedBox(
                width: 12,
                height: 12,
                child: CustomPaint(
                    painter: _DashedCirclePainter(MeraColors.periodActual)),
              ),
              'Prediksi haid',
            ),
            item(
              dot(
                isDark
                    ? const Color(0xFF5DA39C).withValues(alpha: 0.65)
                    : MeraColors.fertile.withValues(alpha: 0.45),
                border: isDark ? const Color(0xFF7BC4BC) : null,
              ),
              'Masa subur',
            ),
            item(dot(MeraColors.ovulation), 'Ovulasi'),
            item(
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
              'Ada gejala',
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedDayCard extends ConsumerWidget {
  const _SelectedDayCard({
    required this.day,
    required this.onEditSymptoms,
    required this.onEditCycle,
    required this.onMarkStart,
  });

  final DateTime day;
  final VoidCallback onEditSymptoms;
  final void Function(CycleLog) onEditCycle;
  final VoidCallback onMarkStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final marks = ref.watch(calendarMarksProvider);
    final today = ref.watch(todayProvider);
    final log = ref.watch(dailyLogsProvider)[dateKey(day)];
    final logs = ref.watch(cycleLogsProvider);

    CycleLog? cycle;
    for (final l in logs) {
      final start = dateOnly(l.startDate);
      final end = l.endDate == null ? start : dateOnly(l.endDate!);
      if (!day.isBefore(start) && !day.isAfter(end)) cycle = l;
    }

    final fertileBadgeColor =
        isDark ? const Color(0xFF7BC4BC) : MeraColors.fertile;
    final tags = <(String, Color)>[
      if (marks.actual.contains(day)) ('Hari haid', MeraColors.periodActual),
      if (marks.predicted.contains(day))
        ('Prediksi haid', MeraColors.periodActual),
      if (marks.ovulation.contains(day))
        ('Perkiraan ovulasi', MeraColors.ovulation),
      if (marks.fertile.contains(day)) ('Masa subur', fertileBadgeColor),
    ];

    final hasLoggedChips = log != null &&
        (log.flowIntensity != 'none' || log.symptoms.isNotEmpty);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.calendar_today_rounded,
                    size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    formatLong(day),
                    style:
                        text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (isSameDay(day, today))
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Hari ini',
                      style: text.labelSmall?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (tags.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final (label, color) in tags)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        label,
                        style: text.labelMedium?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              )
            else
              Text(
                'Tidak ada penanda siklus pada tanggal ini.',
                style:
                    text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            if (hasLoggedChips || log?.notes != null) ...[
              const SizedBox(height: 12),
              Text(
                'Catatan Gejala & Aliran',
                style: text.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              if (hasLoggedChips)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (log.flowIntensity != 'none')
                      Chip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        avatar: const Icon(
                          Icons.water_drop_rounded,
                          size: 15,
                          color: MeraColors.periodActual,
                        ),
                        label: Text(
                          'Aliran: ${flowLabel(flowFromName(log.flowIntensity))}',
                        ),
                      ),
                    for (final s in log.symptoms)
                      Chip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(SymptomCatalog.symptomLabel(s)),
                      ),
                  ],
                ),
              if (log?.notes != null) ...[
                const SizedBox(height: 6),
                Text(
                  log!.notes!,
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onEditSymptoms,
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: Text(log == null ? 'Catat Gejala' : 'Ubah Gejala'),
                  ),
                ),
                if (cycle != null || !day.isAfter(today)) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: cycle != null
                          ? () => onEditCycle(cycle!)
                          : onMarkStart,
                      icon: const Icon(Icons.water_drop_outlined, size: 18),
                      label: Text(cycle != null ? 'Ubah Haid' : 'Mulai Haid'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
