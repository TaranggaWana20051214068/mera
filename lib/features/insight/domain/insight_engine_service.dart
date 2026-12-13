import '../../../core/utils/date_helpers.dart';
import '../../cycle/data/cycle_log.dart';
import '../data/daily_log_model.dart';
import 'insight_models.dart';
import 'symptom_catalog.dart';

/// Mesin insight berbasis aturan medis & analisis pola riwayat pengguna.
/// Dart murni tanpa dependensi Flutter UI.
class InsightEngineService {
  const InsightEngineService();

  static const maxDailyInsights = 3;

  List<InsightResult> evaluateDailySymptoms({
    required CyclePhase phase,
    required FlowIntensity flow,
    required List<String> symptoms,
    int daysLate = 0,
    int dayOfPeriod = 0,
  }) {
    final has = symptoms.toSet().contains;
    bool hasAny(List<String> ids) => ids.any(has);
    final results = <InsightResult>[];

    // --- RED FLAGS ---
    if (flow == FlowIntensity.heavy &&
        hasAny([SymptomIds.severeCramps, SymptomIds.fatigue])) {
      results.add(InsightResult(
        id: 'heavy_flow_pain',
        title: 'Aliran Deras dengan Keluhan Berat',
        explanation:
            'Perdarahan yang sangat deras (misalnya perlu ganti pembalut tiap 1–2 jam) '
            'disertai nyeri hebat atau kelelahan ekstrem merupakan tanda perdarahan haid '
            'berlebih (Heavy Menstrual Bleeding) yang dapat meningkatkan risiko anemia defisiensi besi.',
        actionableTips: [
          'Catat frekuensi ganti pembalut dan adanya gumpalan darah besar (>2,5 cm).',
          'Perbanyak cairan serta asupan makanan kaya zat besi.',
          'Konsultasikan ke dokter jika berlangsung lebih dari beberapa jam atau mengganggu aktivitas.',
        ],
        severity: InsightSeverity.redFlag,
        sourceReference: 'ACOG & CDC — Heavy Menstrual Bleeding',
      ));
    }

    if (dayOfPeriod > 8) {
      results.add(InsightResult(
        id: 'prolonged_period',
        title: 'Durasi Haid Melebihi 8 Hari',
        explanation:
            'Berdasarkan parameter siklus normal FIGO (2018), durasi haid normal umumnya '
            'berlangsung maksimal 8 hari. Perdarahan yang memanjang dapat berkaitan dengan '
            'fluktuasi hormon, mioma, atau kondisi lain yang perlu dievaluasi.',
        actionableTips: [
          'Pantau apakah aliran darah mulai berkurang atau tetap deras.',
          'Catat gejala penyerta seperti pusing, lemas, atau pucat.',
          'Jadwalkan pemeriksaan ke dokter atau bidan bila perdarahan belum berhenti.',
        ],
        severity: InsightSeverity.redFlag,
        sourceReference: 'FIGO (2018) — Normal Menstrual Parameters',
      ));
    }

    if (daysLate >= 14) {
      results.add(_lateOverTwoWeeks(daysLate));
    }

    // --- KOMBINASI FASE + GEJALA ---
    if (phase == CyclePhase.luteal &&
        hasAny([
          SymptomIds.breastTenderness,
          SymptomIds.moodSwing,
          SymptomIds.bloating,
        ])) {
      results.add(InsightResult(
        id: 'luteal_pms',
        title: 'Pola Umum Menjelang Haid (PMS)',
        explanation:
            'Pada fase luteal (setelah ovulasi), fluktuasi hormon progesteron dan estrogen '
            'memengaruhi jalur serotonin di otak serta retensi cairan tubuh, sehingga memicu '
            'nyeri payudara, kembung, dan perubahan suasana hati.',
        actionableTips: [
          'Kompres hangat di area yang tidak nyaman dan kurangi kafein atau garam berlebih.',
          'Aktivitas aerobik ringan 20–30 menit terbukti membantu meredakan gejala PMS.',
          'Jaga jadwal tidur konsisten menjelang hari perkiraan haid.',
        ],
        severity: InsightSeverity.info,
        sourceReference: 'ACOG — Premenstrual Syndrome (PMS)',
      ));
    }

    if (phase == CyclePhase.menstruation && has(SymptomIds.cramps)) {
      results.add(InsightResult(
        id: 'menstruation_cramps',
        title: 'Kram Haid (Dismenore Primer)',
        explanation:
            'Kram di hari awal haid dipicu oleh senyawa prostaglandin yang membuat otot rahim '
            'berkontraksi untuk meluruhkan dinding endometrium. Kadar prostaglandin tertinggi '
            'biasanya terjadi pada 1–2 hari pertama haid lalu berangsur turun.',
        actionableTips: [
          'Kompres hangat (~40°C) di perut bawah — studi klinis menunjukkan terapi panas membantu merilekskan otot rahim.',
          'Minum air hangat dan lakukan peregangan ringan atau jalan santai.',
          'Jika nyeri tidak membaik dengan istirahat atau obat pereda nyeri ringan, periksakan ke dokter.',
        ],
        severity: InsightSeverity.info,
        sourceReference: 'ACOG — Dysmenorrhea (Painful Periods)',
      ));
    }

    if ((phase == CyclePhase.menstruation || phase == CyclePhase.luteal) &&
        has(SymptomIds.headache)) {
      results.add(InsightResult(
        id: 'menstrual_headache',
        title: 'Sakit Kepala Terkait Perubahan Hormon',
        explanation:
            'Penurunan tajam hormon estrogen tepat sebelum dan di awal haid merupakan pemicu '
            'medis yang umum untuk sakit kepala hormonal atau migrain menstruasi.',
        actionableTips: [
          'Jaga hidrasi dan hindari telat makan agar gula darah tetap stabil.',
          'Istirahat di ruangan redup dan tenang saat kepala mulai berdenyut.',
          'Catat pola sakit kepala tiap siklus — berguna bila perlu dibahas dengan dokter.',
        ],
        severity: InsightSeverity.info,
        sourceReference: 'American Migraine Foundation & ACOG',
      ));
    }

    if (phase == CyclePhase.menstruation &&
        hasAny([SymptomIds.nausea, SymptomIds.bloating])) {
      results.add(InsightResult(
        id: 'menstrual_gi',
        title: 'Keluhan Pencernaan Saat Haid',
        explanation:
            'Prostaglandin yang dilepaskan rahim saat haid juga dapat memengaruhi otot polos '
            'saluran cerna di dekatnya, sehingga menimbulkan rasa mual, kembung, atau perubahan pola BAB.',
        actionableTips: [
          'Pilih porsi makan kecil tapi lebih sering dengan makanan hangat dan mudah dicerna.',
          'Kurangi makanan sangat pedas, berlemak tinggi, atau bersoda untuk sementara.',
        ],
        severity: InsightSeverity.info,
        sourceReference: 'NIH / StatPearls — Menstrual Physiology',
      ));
    }

    if (phase == CyclePhase.late &&
        hasAny([
          SymptomIds.breastTenderness,
          SymptomIds.nausea,
          SymptomIds.spotting,
        ])) {
      results.add(InsightResult(
        id: 'late_phase_symptoms',
        title: 'Gejala Saat Haid Belum Datang',
        explanation:
            'Nyeri payudara, mual, atau bercak ringan saat haid terlambat bisa terjadi akibat '
            'progesteron fase luteal yang bertahan lebih lama (PMS tertunda) maupun tanda awal '
            'kehamilan karena peningkatan hormon hCG.',
        actionableTips: [
          'Amati perkembangan gejala selama 2–3 hari ke depan.',
          'Jika ada kemungkinan kehamilan, lakukan tes kehamilan menggunakan urine pertama di pagi hari.',
          'Tetap catat gejala harian agar polanya mudah ditinjau.',
        ],
        severity: InsightSeverity.attention,
        sourceReference: 'NHS & ACOG — Early Pregnancy vs. PMS',
      ));
    }

    if (phase == CyclePhase.ovulation &&
        hasAny([SymptomIds.cramps, SymptomIds.spotting])) {
      results.add(InsightResult(
        id: 'ovulation_pain',
        title: 'Kemungkinan Nyeri Ovulasi (Mittelschmerz)',
        explanation:
            'Kram ringan di satu sisi perut bawah atau bercak singkat di sekitar pertengahan '
            'siklus umumnya disebabkan oleh pecahnya folikel ovarium saat melepaskan sel telur '
            '(mittelschmerz), dan biasanya reda dalam beberapa jam hingga 1–2 hari.',
        actionableTips: [
          'Kompres hangat atau istirahat singkat bila terasa mengganggu.',
          'Segera periksa ke dokter jika nyeri sangat tajam, disertai demam, atau tidak mereda lebih dari 48 jam.',
        ],
        severity: InsightSeverity.info,
        sourceReference: 'StatPearls (NIH) — Mittelschmerz',
      ));
    }

    if (results.isEmpty && symptoms.isNotEmpty) {
      results.add(InsightResult(
        id: 'fallback_logged',
        title: 'Catatan Tersimpan',
        explanation:
            'Terima kasih sudah mencatat. Pencatatan gejala secara rutin membantu Mera '
            'mengenali pola berulang di siklusmu pada bulan-bulan berikutnya.',
        actionableTips: [
          'Lanjutkan pencatatan harian, sekecil apa pun gejalanya.',
        ],
        severity: InsightSeverity.info,
      ));
    }

    return _prioritize(results, maxDailyInsights);
  }

  List<InsightResult> evaluateLatePeriod({
    required int daysLate,
    required List<String> selectedFactors,
    required List<String> symptoms,
  }) {
    final factors = selectedFactors.toSet();
    final results = <InsightResult>[];

    if (daysLate >= 14) results.add(_lateOverTwoWeeks(daysLate));

    if (factors.contains(LateFactorIds.highStress) ||
        factors.contains(LateFactorIds.poorSleep)) {
      results.add(InsightResult(
        id: 'late_stress_sleep',
        title: 'Pengaruh Stres & Pola Tidur ke Ovulasi',
        explanation:
            'Stres kronis dan kurang tidur meningkatkan hormon kortisol serta mengganggu '
            'sumbu hipotalamus–pituitari–ovarium (HPO axis). Akibatnya pelepasan hormon GnRH '
            'melambat, ovulasi tertunda, dan jadwal haid ikut bergeser mundur.',
        actionableTips: [
          'Usahakan tidur 7–8 jam dengan jam tidur yang stabil.',
          'Luangkan 10–15 menit teknik relaksasi: napas dalam, jalan santai, atau peregangan.',
          'Beri waktu beberapa hari agar ritme hormon kembali seimbang.',
        ],
        severity: InsightSeverity.info,
        sourceReference: 'Endocrine Society & NIH — Stress and the HPO Axis',
      ));
    }

    if (factors.contains(LateFactorIds.weightChange) ||
        factors.contains(LateFactorIds.heavyExercise)) {
      results.add(InsightResult(
        id: 'late_energy_balance',
        title: 'Keseimbangan Energi & Berat Badan',
        explanation:
            'Defisit energi yang besar, perubahan berat badan drastis, atau latihan fisik '
            'berintensitas tinggi dapat menekan sinyal GnRH di hipotalamus (amenore hipotalamus '
            'fungsional), sehingga siklus bisa mundur atau terlewat sementara.',
        actionableTips: [
          'Pastikan asupan kalori dan gizi seimbang mencukupi kebutuhan aktivitasmu.',
          'Jadwalkan hari pemulihan (rest day) di antara sesi olahraga berat.',
        ],
        severity: InsightSeverity.info,
        sourceReference: 'Endocrine Society — Functional Hypothalamic Amenorrhea',
      ));
    }

    if (factors.contains(LateFactorIds.illnessOrMeds)) {
      results.add(InsightResult(
        id: 'late_illness_meds',
        title: 'Pemulihan Sakit atau Pengaruh Obat',
        explanation:
            'Infeksi akut, gangguan tiroid, atau obat tertentu (seperti kontrasepsi hormonal, '
            'kortikosteroid, maupun beberapa obat psikiatri) dapat menggeser jadwal ovulasi '
            'dan siklus haid untuk sementara.',
        actionableTips: [
          'Diskusikan dengan dokter atau apoteker bila kamu baru memulai atau menghentikan obat rutin.',
          'Pantau apakah siklus kembali ke pola biasa dalam 1–2 bulan ke depan.',
        ],
        severity: InsightSeverity.info,
        sourceReference: 'NHS — Stopped or Missed Periods',
      ));
    }

    if (factors.contains(LateFactorIds.travelOrRoutineChange)) {
      results.add(InsightResult(
        id: 'late_routine_change',
        title: 'Perubahan Ritme Sirkadian & Rutinitas',
        explanation:
            'Bepergian lintas zona waktu, kerja shift, atau perubahan rutinitas mendadak '
            'memengaruhi ritme sirkadian yang ikut mengatur waktu sekresi hormon reproduksi, '
            'sehingga haid dapat bergeser beberapa hari.',
        actionableTips: [
          'Kembalikan jam tidur dan waktu makan ke pola teratur secara bertahap.',
        ],
        severity: InsightSeverity.info,
        sourceReference: 'NIH — Circadian Rhythm & Menstrual Cycle',
      ));
    }

    const pregnancyHints = [
      SymptomIds.breastTenderness,
      SymptomIds.nausea,
      SymptomIds.spotting,
    ];
    if (daysLate >= 5 && symptoms.any(pregnancyHints.contains)) {
      results.add(InsightResult(
        id: 'late_possible_pregnancy',
        title: 'Pertimbangkan Tes Kehamilan',
        explanation:
            'Kombinasi haid terlambat dengan nyeri payudara, mual, atau bercak ringan bisa '
            'merupakan tanda awal kehamilan (peningkatan hormon hCG), meski dapat juga '
            'disebabkan oleh variasi hormon lainnya.',
        actionableTips: [
          'Lakukan tes kehamilan di pagi hari bila ada kemungkinan kehamilan.',
          'Ulangi tes 3–5 hari kemudian jika hasil negatif namun haid belum juga datang.',
        ],
        severity: InsightSeverity.attention,
        sourceReference: 'ACOG — Early Pregnancy Evaluation',
      ));
    }

    if (factors.isEmpty && daysLate >= 5) {
      results.add(InsightResult(
        id: 'late_general_causes',
        title: 'Penyebab Umum Telat Haid',
        explanation:
            'Menurut pedoman klinis, keterlambatan haid paling sering dipicu oleh stres, '
            'gangguan tidur, fluktuasi hormon (termasuk PCOS atau tiroid), perubahan berat '
            'badan, atau kehamilan. Sesekali terlambat beberapa hari masih tergolong umum.',
        actionableTips: [
          'Pertimbangkan tes kehamilan jika kemungkinan itu ada.',
          'Periksa ke dokter bila telat > 14 hari, haid tidak datang 3 bulan berturut-turut, atau disertai nyeri hebat.',
        ],
        severity: InsightSeverity.attention,
        sourceReference: 'ACOG & NHS — Missed or Late Periods',
      ));
    }

    if (results.isEmpty) {
      results.add(InsightResult(
        id: 'late_short',
        title: 'Variasi Siklus Masih Wajar',
        explanation:
            'Berdasarkan kriteria FIGO (2018), variasi antar siklus hingga 7–9 hari masih '
            'termasuk rentang normal karena waktu ovulasi dapat bergeser sedikit tiap bulannya.',
        actionableTips: [
          'Tunggu beberapa hari sambil tetap mencatat gejala harian.',
          'Pilih faktor yang kamu alami agar Mera bisa memberi gambaran lebih spesifik.',
        ],
        severity: InsightSeverity.info,
        sourceReference: 'FIGO (2018) — Normal Menstrual Parameters',
      ));
    }

    return _prioritize(results, null);
  }

  /// Analisis pola personal dari riwayat siklus & catatan harian pengguna (100% offline).
  List<InsightResult> evaluateCyclePatterns({
    required List<CycleLog> cycleLogs,
    required Map<String, DailyLog> dailyLogs,
    List<String> todaySymptoms = const [],
  }) {
    final results = <InsightResult>[];
    final sorted = List<CycleLog>.of(cycleLogs)
      ..sort((a, b) => a.startDate.compareTo(b.startDate));

    // 1. Analisis panjang & keteraturan siklus (FIGO 2018: 24–38 hari, variasi <= 9 hari)
    if (sorted.length >= 3) {
      final intervals = <int>[
        for (var i = 1; i < sorted.length; i++)
          daysBetween(sorted[i - 1].startDate, sorted[i].startDate),
      ];
      final recent = intervals.length > 6
          ? intervals.sublist(intervals.length - 6)
          : intervals;
      final minLen = recent.reduce((a, b) => a < b ? a : b);
      final maxLen = recent.reduce((a, b) => a > b ? a : b);
      final avgLen =
          (recent.reduce((a, b) => a + b) / recent.length).round();
      final variation = maxLen - minLen;

      if (avgLen < 24 || avgLen > 38) {
        results.add(InsightResult(
          id: 'pattern_cycle_outside_normal',
          title: 'Rata-rata Siklus di Luar Rentang Umum',
          explanation:
              'Rata-rata panjang siklusmu adalah $avgLen hari (rentang $minLen–$maxLen hari '
              'dari ${recent.length} siklus terakhir). Secara medis (FIGO 2018), rentang siklus '
              'dewasa yang umum adalah 24–38 hari.',
          actionableTips: [
            'Teruskan pencatatan agar tren jangka panjang terlihat jelas.',
            'Bila pola ini menetap atau disertai keluhan lain, bawa riwayat dari tab Statistik saat berkonsultasi ke dokter.',
          ],
          severity: InsightSeverity.attention,
          sourceReference: 'FIGO (2018) — Normal Menstrual Parameters',
        ));
      } else if (variation >= 10) {
        results.add(InsightResult(
          id: 'pattern_cycle_irregular',
          title: 'Panjang Siklus Cukup Bervariasi',
          explanation:
              'Dalam ${recent.length} siklus terakhirmu, panjang siklus berkisar antara '
              '$minLen hingga $maxLen hari (selisih $variation hari). Pedoman FIGO mengklasifikasikan '
              'selisih > 9 hari antar siklus sebagai siklus tidak teratur.',
          actionableTips: [
            'Perhatikan apakah siklus memanjang saat stres tinggi atau pola tidur terganggu.',
            'Evaluasi ke dokter dianjurkan jika ketidakteraturan terus berlangsung beberapa bulan.',
          ],
          severity: InsightSeverity.attention,
          sourceReference: 'FIGO (2018) — Cycle Regularity Criteria',
        ));
      } else {
        results.add(InsightResult(
          id: 'pattern_cycle_regular',
          title: 'Pola Siklusmu Cenderung Teratur',
          explanation:
              'Dari ${recent.length} siklus terakhir, panjang siklusmu berkisar $minLen–$maxLen hari '
              '(rata-rata $avgLen hari). Ini berada dalam rentang normal FIGO (24–38 hari dengan variasi ≤ 9 hari).',
          actionableTips: [
            'Pertahankan gaya hidup sehat dan pencatatan rutin agar prediksi tetap akurat.',
          ],
          severity: InsightSeverity.info,
          sourceReference: 'FIGO (2018) — Normal Menstrual Parameters',
        ));
      }
    }

    // 2. Deteksi gejala berulang dari riwayat catatan harian pengguna
    if (todaySymptoms.isNotEmpty && dailyLogs.length >= 3) {
      final counts = <String, int>{};
      for (final log in dailyLogs.values) {
        for (final s in log.symptoms) {
          counts[s] = (counts[s] ?? 0) + 1;
        }
      }
      final recurring = todaySymptoms
          .where((s) => (counts[s] ?? 0) >= 3)
          .toList()
        ..sort((a, b) => (counts[b] ?? 0).compareTo(counts[a] ?? 0));

      if (recurring.isNotEmpty) {
        final top = recurring.first;
        final count = counts[top]!;
        final label = SymptomCatalog.symptomLabel(top).toLowerCase();
        results.add(InsightResult(
          id: 'pattern_recurring_symptom',
          title: 'Pola Personal: ${SymptomCatalog.symptomLabel(top)} Berulang',
          explanation:
              'Berdasarkan catatanmu di Mera, keluhan $label sudah tercatat sebanyak $count kali. '
              'Mengenali gejala yang rutin berulang membantumu menyiapkan penanganan lebih awal '
              'dan menjadi informasi penting jika perlu berkonsultasi ke tenaga medis.',
          actionableTips: [
            'Catat apakah intensitas $label membaik atau makin berat dari siklus ke siklus.',
            'Gunakan fitur Export Backup atau catatan di tab Statistik sebagai ringkasan saat periksa.',
          ],
          severity: InsightSeverity.info,
          sourceReference: 'Analisis Riwayat Pribadi (Offline)',
        ));
      }
    }

    return _prioritize(results, 2);
  }

  InsightResult _lateOverTwoWeeks(int daysLate) => InsightResult(
        id: 'late_over_two_weeks',
        title: 'Telat Lebih dari 2 Minggu',
        explanation:
            'Haidmu terlambat $daysLate hari. Keterlambatan lebih dari 14 hari dari perkiraan '
            'perlu evaluasi lebih lanjut untuk memastikan penyebabnya — mulai dari kehamilan, '
            'stres berat, hingga kondisi hormon seperti PCOS atau gangguan tiroid.',
        actionableTips: [
          'Lakukan tes kehamilan jika relevan.',
          'Jadwalkan pemeriksaan ke dokter atau bidan untuk evaluasi medis.',
        ],
        severity: InsightSeverity.redFlag,
        sourceReference: 'ACOG & FIGO — Evaluation of Delayed Menstruation',
      );

  List<InsightResult> _prioritize(List<InsightResult> input, int? limit) {
    final sorted = List<InsightResult>.of(input);
    // sort Dart tidak stabil; sertakan indeks asli sebagai tie-breaker.
    final order = {for (var i = 0; i < input.length; i++) input[i]: i};
    sorted.sort((a, b) {
      final c = a.severity.index.compareTo(b.severity.index);
      return c != 0 ? c : order[a]!.compareTo(order[b]!);
    });
    return limit == null || sorted.length <= limit
        ? sorted
        : sorted.sublist(0, limit);
  }
}
