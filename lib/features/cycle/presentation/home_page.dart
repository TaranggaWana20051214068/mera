import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/mera_theme.dart';
import '../../../core/utils/date_helpers.dart';
import '../../insight/data/daily_log_model.dart';
import '../../insight/domain/insight_models.dart';
import '../../insight/domain/symptom_catalog.dart';
import '../../insight/presentation/daily_log_sheet.dart';
import '../../insight/presentation/insight_provider.dart';
import '../../insight/presentation/late_period_check_sheet.dart';
import '../../insight/presentation/widgets/dynamic_insight_card.dart';
import '../../settings/presentation/settings_provider.dart';
import '../domain/cycle_calculator_service.dart';
import 'cycle_edit_sheet.dart';
import 'cycle_providers.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(cycleSummaryProvider);
    final insights = ref.watch(dailyInsightsProvider);
    final patternInsights = ref.watch(cyclePatternInsightsProvider);
    final todayLog = ref.watch(todayLogProvider);
    final themePref = ref.watch(settingsProvider.select((st) => st.themeMode));
    final notifier = ref.read(cycleLogsProvider.notifier);
    final p = s.prediction;

    final themeIcon = switch (themePref) {
      'light' => Icons.light_mode_rounded,
      'dark' => Icons.dark_mode_rounded,
      _ => Icons.brightness_auto_rounded,
    };
    final themeTooltip = switch (themePref) {
      'light' => 'Tema: Terang (ketuk untuk ubah)',
      'dark' => 'Tema: Gelap (ketuk untuk ubah)',
      _ => 'Tema: Ikuti Sistem (ketuk untuk ubah)',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mera'),
        actions: [
          IconButton(
            tooltip: themeTooltip,
            icon: Icon(themeIcon),
            onPressed: () {
              final next = switch (themePref) {
                'system' => 'light',
                'light' => 'dark',
                _ => 'system',
              };
              ref
                  .read(settingsProvider.notifier)
                  .update((cur) => cur.copyWith(themeMode: next));
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Center(
            child: Text(
              formatLong(s.today),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          const SizedBox(height: 16),
          _CycleHeroCard(summary: s),
          const SizedBox(height: 16),
          if (s.status.daysLate >= 2) ...[
            _LateBanner(
              daysLate: s.status.daysLate,
              onTap: () => showLatePeriodCheckSheet(context, s.status.daysLate),
            ),
            const SizedBox(height: 14),
          ],
          _ActionRow(
            summary: s,
            todayLog: todayLog,
            notifier: notifier,
            onLogSymptoms: () => showDailyLogSheet(context, s.today),
          ),
          const SizedBox(height: 20),
          if (insights.isNotEmpty || patternInsights.isNotEmpty) ...[
            DynamicInsightCard(insights: [...insights, ...patternInsights]),
            const SizedBox(height: 16),
          ] else ...[
            _PhaseGuideCard(
              summary: s,
              onLogSymptoms: () => showDailyLogSheet(context, s.today),
            ),
            const SizedBox(height: 16),
          ],
          if (todayLog != null &&
              (todayLog.symptoms.isNotEmpty ||
                  todayLog.flowIntensity != 'none')) ...[
            _TodayLoggedStrip(
              log: todayLog,
              onEdit: () => showDailyLogSheet(context, s.today),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MetricCard(
                  icon: Icons.water_drop_rounded,
                  color: MeraColors.periodActual,
                  title: 'Prediksi Haid',
                  value: p == null ? 'Belum ada' : formatShort(p.nextPeriod),
                  subtitle: p == null
                      ? 'Catat haid pertama'
                      : _relativeDaysLabel(daysBetween(s.today, p.nextPeriod)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  icon: Icons.spa_rounded,
                  color: MeraColors.fertile,
                  title: 'Masa Subur',
                  value: p == null
                      ? 'Belum ada'
                      : '${formatShort(p.fertileStart)} – ${formatShort(p.fertileEnd)}',
                  subtitle: p == null
                      ? 'Menunggu data'
                      : 'Ovulasi ${formatShort(p.ovulation)}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _relativeDaysLabel(int diff) {
    if (diff == 0) return 'Diperkirakan hari ini';
    if (diff > 0) return 'Dalam $diff hari';
    return 'Telat ${-diff} hari';
  }
}

class _CycleHeroCard extends StatelessWidget {
  const _CycleHeroCard({required this.summary});
  final CycleSummary summary;

  (String phaseLabel, String headline, String subtitle, Color accent,
      double progress) _resolve(ColorScheme scheme) {
    final st = summary.status;
    final p = summary.prediction;
    final cycleDay = summary.logs.isEmpty
        ? 0
        : (daysBetween(summary.logs.last.startDate, summary.today) + 1)
            .clamp(1, 99);
    final progress = summary.avgCycle > 0
        ? (cycleDay / summary.avgCycle).clamp(0.0, 1.0)
        : 0.0;

    return switch (st.type) {
      CycleStatusType.noData => (
          'MULAI MELACAK',
          'Selamat datang',
          'Catat hari pertama haidmu untuk melihat prediksi & insight',
          scheme.primary,
          0.0,
        ),
      CycleStatusType.menstruating => (
          'FASE MENSTRUASI',
          'Hari ke-${st.dayOfPeriod}',
          'Siklus hari ke-$cycleDay dari ~${summary.avgCycle} hari',
          MeraColors.periodActual,
          progress,
        ),
      CycleStatusType.fertile => (
          st.phase == CyclePhase.ovulation ? 'PERKIRAAN OVULASI' : 'MASA SUBUR',
          'Masa Subur',
          p == null
              ? 'Peluang hamil lebih tinggi'
              : 'Haid berikutnya dalam ${st.daysUntilNextPeriod} hari',
          st.phase == CyclePhase.ovulation
              ? MeraColors.ovulation
              : MeraColors.fertile,
          progress,
        ),
      CycleStatusType.late => (
          'HAID TERLAMBAT',
          'Telat ${st.daysLate} hari',
          'Melewati perkiraan siklus ${summary.avgCycle} hari',
          const Color(0xFFD9772B),
          1.0,
        ),
      CycleStatusType.upcoming => (
          'FASE LUTEAL',
          st.daysUntilNextPeriod == 0
              ? 'Hari Ini'
              : 'H-${st.daysUntilNextPeriod} Haid',
          st.daysUntilNextPeriod == 0
              ? 'Haid diperkirakan dimulai hari ini'
              : 'Menjelang haid • Siklus hari ke-$cycleDay',
          MeraColors.periodActual,
          progress,
        ),
      CycleStatusType.normal => (
          st.phase == CyclePhase.luteal ? 'FASE LUTEAL' : 'FASE FOLIKULER',
          'Haid ${st.daysUntilNextPeriod} hari lagi',
          'Siklus hari ke-$cycleDay dari ~${summary.avgCycle} hari',
          scheme.primary,
          progress,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (phaseLabel, headline, subtitle, accent, progress) =
        _resolve(scheme);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: isDark ? 0.24 : 0.12),
            scheme.surfaceContainerLow,
          ],
        ),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.35 : 0.25),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.28 : 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              phaseLabel,
              style: text.labelSmall?.copyWith(
                color: isDark ? Colors.white : accent,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 210,
            height: 210,
            child: CustomPaint(
              painter: _RingPainter(
                progress: progress,
                accent: accent,
                track: accent.withValues(alpha: isDark ? 0.18 : 0.14),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        headline,
                        textAlign: TextAlign.center,
                        style: text.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.accent,
    required this.track,
  });

  final double progress;
  final Color accent;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawOval(rect, trackPaint);

    if (progress <= 0) return;
    final arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [accent, Color.lerp(accent, Colors.white, 0.35)!],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.04, 1.0),
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.accent != accent || old.track != track;
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.summary,
    required this.todayLog,
    required this.notifier,
    required this.onLogSymptoms,
  });

  final CycleSummary summary;
  final DailyLog? todayLog;
  final CycleLogsNotifier notifier;
  final VoidCallback onLogSymptoms;

  @override
  Widget build(BuildContext context) {
    final today = summary.today;
    final menstruating = summary.status.type == CycleStatusType.menstruating;
    final symptomCount = todayLog?.symptoms.length ?? 0;

    final scheme = Theme.of(context).colorScheme;
    final Widget primaryButton;
    if (summary.openLog != null) {
      primaryButton = FilledButton.icon(
        onPressed: () => notifier.endPeriod(today),
        icon: const Icon(Icons.check_circle_outline_rounded),
        label: const Text('Selesai Haid'),
      );
    } else if (menstruating) {
      primaryButton = FilledButton.tonalIcon(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.onPrimaryContainer,
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.55)),
        ),
        onPressed: summary.logs.isEmpty
            ? null
            : () => showCycleEditSheet(context, log: summary.logs.last),
        icon: const Icon(Icons.check_circle_rounded, size: 19),
        label: const Text('Haid Selesai'),
      );
    } else {
      primaryButton = FilledButton.icon(
        onPressed: () => notifier.startPeriod(today),
        icon: const Icon(Icons.water_drop_outlined),
        label: const Text('Mulai Haid'),
      );
    }

    return Row(
      children: [
        Expanded(child: primaryButton),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onLogSymptoms,
            icon: const Icon(Icons.edit_note_rounded),
            label: Text(
              symptomCount > 0 ? 'Gejala ($symptomCount)' : 'Catat Gejala',
            ),
          ),
        ),
      ],
    );
  }
}

class _PhaseGuideCard extends StatelessWidget {
  const _PhaseGuideCard({
    required this.summary,
    required this.onLogSymptoms,
  });

  final CycleSummary summary;
  final VoidCallback onLogSymptoms;

  (String title, String body, String tip, String? source) _content() {
    final st = summary.status;
    if (st.type == CycleStatusType.noData) {
      return (
        'Kenali Pola Siklusmu',
        'Catat hari pertama haid dan gejala harianmu agar Mera dapat menghitung prediksi haid, masa subur, serta memberi penjelasan berbasis literatur medis.',
        'Semua data disimpan lokal di HP-mu dan tetap jalan tanpa internet.',
        null,
      );
    }
    return switch (st.phase) {
      CyclePhase.menstruation => (
          'Fisiologi Fase Menstruasi',
          'Kadar estrogen dan progesteron turun ke titik terendah sehingga dinding endometrium meluruh. Pelepasan prostaglandin memicu kontraksi rahim yang wajar menimbulkan kram ringan di hari-hari awal.',
          'Tips: Kompres hangat (~40°C), cukup cairan, dan asupan zat besi membantu menjaga energi selama haid.',
          'ACOG & NIH — Menstrual Cycle Physiology',
        ),
      CyclePhase.follicular => (
          'Fisiologi Fase Folikuler',
          'Hormon FSH merangsang pematangan folikel ovarium sementara estrogen mulai meningkat bertahap untuk membangun kembali lapisan rahim. Banyak penelitian mencatat peningkatan fokus dan energi di fase ini.',
          'Tips: Waktu yang baik untuk olahraga rutin dan menjaga pola tidur konsisten.',
          'NIH / StatPearls — Physiology, Menstrual Cycle',
        ),
      CyclePhase.ovulation => (
          'Fisiologi Sekitar Ovulasi',
          'Lonjakan hormon LH (LH surge) memicu pelepasan sel telur dari ovarium sekitar 14 hari sebelum haid berikutnya. Sel telur bertahan ~12–24 jam, sementara sperma dapat bertahan hingga 5 hari di saluran reproduksi.',
          'Tips: Perhatikan lendir serviks bening/elastis atau kram ringan singkat (mittelschmerz) yang umum terjadi.',
          'ACOG & WHO — Ovulation & Fertile Window',
        ),
      CyclePhase.luteal => (
          'Fisiologi Fase Luteal',
          'Korpus luteum menghasilkan progesteron tinggi untuk menstabilkan dinding rahim. Jika tidak terjadi pembuahan, progesteron dan estrogen turun menjelang haid — memengaruhi serotonin dan memicu gejala PMS.',
          'Tips: Kurangi kafein/garam berlebih dan tetap aktif bergerak ringan untuk meredakan kembung atau mood swing.',
          'ACOG — Premenstrual Syndrome (PMS)',
        ),
      CyclePhase.late => (
          'Mengapa Haid Bisa Terlambat?',
          'Menurut pedoman FIGO (2018), variasi panjang siklus hingga 7–9 hari masih tergolong normal karena waktu ovulasi dapat bergeser akibat stres (kortisol), kurang tidur, atau perubahan rutinitas.',
          'Tips: Gunakan fitur Cek Telat Haid di atas atau catat gejala hari ini untuk analisis lebih spesifik.',
          'FIGO (2018) & NHS — Late Periods',
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final (title, body, tip, source) = _content();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 18,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              body,
              style: text.bodyMedium?.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.88),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                tip,
                style: text.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ),
            if (source != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.menu_book_rounded,
                      size: 14, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Referensi: $source',
                      style: text.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onLogSymptoms,
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: const Text('Catat gejala untuk insight personal'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayLoggedStrip extends StatelessWidget {
  const _TodayLoggedStrip({required this.log, required this.onEdit});
  final DailyLog log;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('Catatan Hari Ini',
                      style: text.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text('Ubah',
                      style: text.labelMedium
                          ?.copyWith(color: scheme.primary)),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (log.flowIntensity != 'none')
                    Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(Icons.water_drop_rounded,
                          size: 16, color: MeraColors.periodActual),
                      label: Text(
                          'Aliran: ${flowLabel(flowFromName(log.flowIntensity))}'),
                    ),
                  for (final s in log.symptoms)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(SymptomCatalog.symptomLabel(s)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LateBanner extends StatelessWidget {
  const _LateBanner({required this.daysLate, required this.onTap});
  final int daysLate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.tertiaryContainer,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.help_outline_rounded,
                  color: scheme.onTertiaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Haid telat $daysLate hari? Cek kemungkinan penyebabnya',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: scheme.onTertiaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: scheme.onTertiaryContainer),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String subtitle;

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
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(title,
                style: text.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 4),
            Text(
              value,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
