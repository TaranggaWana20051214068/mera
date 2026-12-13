import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/mera_theme.dart';
import '../../../core/utils/date_helpers.dart';
import '../../cycle/data/cycle_log.dart';
import '../../cycle/presentation/cycle_providers.dart';
import '../../settings/presentation/settings_provider.dart';

class _PolicyItem {
  const _PolicyItem(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;
}

const _policyItems = [
  _PolicyItem(
    Icons.phonelink_lock_rounded,
    '100% Lokal di Perangkatmu (Offline-First)',
    'Seluruh data siklus, gejala harian, dan pengaturan disimpan hanya di '
        'memori HP-mu. Mera tidak mengirim atau menjual data kesehatanmu ke server luar.',
  ),
  _PolicyItem(
    Icons.health_and_safety_outlined,
    'Edukasi, Bukan Diagnosis Medis',
    'Prediksi siklus dan insight disusun berdasarkan literatur medis umum '
        '(FIGO, ACOG, NIH) sebagai informasi edukatif dan tidak menggantikan '
        'pemeriksaan dokter atau bidan.',
  ),
  _PolicyItem(
    Icons.manage_accounts_outlined,
    'Kendali Penuh atas Datamu',
    'Kamu dapat mencadangkan (Export JSON), memulihkan (Import), mengunci '
        'aplikasi dengan sidik jari/PIN, atau menghapus seluruh data secara permanen kapan saja.',
  ),
  _PolicyItem(
    Icons.auto_awesome_outlined,
    'Fitur Asisten di Masa Depan (Opsional)',
    'Apabila di masa mendatang Mera menyediakan fitur asisten pintar yang '
        'memerlukan pemrosesan data tambahan, Mera akan selalu meminta '
        'persetujuan terpisah (opt-in) terlebih dahulu.',
  ),
];

/// Modal untuk membaca kembali Kebijakan Privasi & Ketentuan dari Pengaturan.
Future<void> showPrivacyPolicySheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Kebijakan Privasi & Ketentuan',
                style: Theme.of(c)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              for (final item in _policyItems)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _PolicyTile(item: item),
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(c),
                  child: const Text('Mengerti'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _step = 0;
  bool _accepted = false;
  int _cycleLength = AppConstants.defaultCycleLength;
  int _periodLength = AppConstants.defaultPeriodLength;
  DateTime? _lastStartDate;

  Future<void> _pickLastStart() async {
    final now = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastStartDate ?? now,
      firstDate: addDays(now, -120),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _lastStartDate = dateOnly(picked));
    }
  }

  Future<void> _finish() async {
    await ref.read(settingsProvider.notifier).update(
          (s) => s.copyWith(
            defaultCycleLength: _cycleLength,
            defaultPeriodLength: _periodLength,
            onboardingCompleted: true,
          ),
        );
    if (_lastStartDate != null) {
      final today = dateOnly(DateTime.now());
      final guessedEnd = addDays(_lastStartDate!, _periodLength - 1);
      final endDate = guessedEnd.isBefore(today) ? guessedEnd : null;
      await ref.read(cycleLogsProvider.notifier).upsert(
            CycleLog(
              id: const Uuid().v4(),
              startDate: _lastStartDate!,
              endDate: endDate,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _step == 0 ? 0.5 : 1.0,
                        minHeight: 6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Langkah ${_step + 1}/2',
                    style: text.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: _step == 0
                    ? _buildPolicyStep(context)
                    : _buildSetupStep(context),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border(
                  top: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
              ),
              child: _step == 0
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: _accepted,
                          onChanged: (v) =>
                              setState(() => _accepted = v ?? false),
                          title: Text(
                            'Saya telah membaca dan menyetujui Kebijakan Privasi & Ketentuan Mera.',
                            style: text.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _accepted
                                ? () => setState(() => _step = 1)
                                : null,
                            child: const Text('Setuju & Lanjutkan'),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        OutlinedButton(
                          onPressed: () => setState(() => _step = 0),
                          child: const Text('Kembali'),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: _finish,
                            child: const Text('Mulai Gunakan Mera'),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPolicyStep(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: MeraColors.periodActual.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(
            Icons.water_drop_rounded,
            color: MeraColors.periodActual,
            size: 30,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Selamat datang di Mera',
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Sebelum mulai melacak siklusmu, yuk pahami bagaimana Mera menjaga privasi dan datamu.',
          style: text.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),
        for (final item in _policyItems)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _PolicyTile(item: item),
          ),
      ],
    );
  }

  Widget _buildSetupStep(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Atur Siklus Awalmu',
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Informasi ini membantu Mera menghitung prediksi sejak hari pertama. Kamu bisa mengubahnya kapan saja di Pengaturan.',
          style: text.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Rata-rata panjang siklus', style: text.bodyMedium),
                    Text(
                      '$_cycleLength hari',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  min: 21,
                  max: 45,
                  divisions: 24,
                  value: _cycleLength.toDouble(),
                  onChanged: (v) => setState(() => _cycleLength = v.round()),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Rata-rata durasi haid', style: text.bodyMedium),
                    Text(
                      '$_periodLength hari',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  min: 2,
                  max: 10,
                  divisions: 8,
                  value: _periodLength.toDouble(),
                  onChanged: (v) => setState(() => _periodLength = v.round()),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: _pickLastStart,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.calendar_month_rounded,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hari pertama haid terakhir (opsional)',
                          style: text.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _lastStartDate == null
                              ? 'Ketuk untuk memilih tanggal'
                              : formatLong(_lastStartDate!),
                          style: text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_lastStartDate != null)
                    IconButton(
                      tooltip: 'Hapus tanggal',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => setState(() => _lastStartDate = null),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PolicyTile extends StatelessWidget {
  const _PolicyTile({required this.item});
  final _PolicyItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(item.icon, size: 20, color: scheme.onPrimaryContainer),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style:
                        text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
