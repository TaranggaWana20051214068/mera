import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/app_lock_service.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/date_helpers.dart';
import '../../cycle/data/cycle_log.dart';
import '../../cycle/presentation/cycle_providers.dart';
import '../../insight/data/daily_log_model.dart';
import '../../insight/presentation/insight_provider.dart';
import '../../onboarding/presentation/onboarding_page.dart';
import '../data/user_settings.dart';
import 'settings_provider.dart';

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    cycleBox: Hive.box<CycleLog>(AppConstants.cycleLogsBox),
    dailyBox: Hive.box<DailyLog>(AppConstants.dailyLogsBox),
    settingsBox: Hive.box<UserSettings>(AppConstants.userSettingsBox),
  ),
);

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  void _snack(BuildContext context, String msg) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _saveToDevice(BuildContext context, WidgetRef ref) async {
    try {
      final saved = await ref.read(backupServiceProvider).saveToDevice();
      if (saved != null && context.mounted) {
        _snack(context, 'Backup berhasil disimpan ke perangkat.');
      }
    } catch (e) {
      if (context.mounted) _snack(context, 'Gagal menyimpan backup: $e');
    }
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(backupServiceProvider).exportAndShare();
    } catch (e) {
      if (context.mounted) _snack(context, 'Gagal membagikan backup: $e');
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final service = ref.read(backupServiceProvider);
    final ParsedBackup? parsed;
    try {
      parsed = await service.pickAndValidateBackup();
    } on FormatException catch (e) {
      if (context.mounted) _snack(context, 'File tidak valid: ${e.message}');
      return;
    } catch (e) {
      if (context.mounted) _snack(context, 'Gagal membaca file: $e');
      return;
    }
    if (parsed == null || !context.mounted) return;

    final currentCycles = ref.read(cycleLogsProvider).length;
    final currentDailies = ref.read(dailyLogsProvider).length;
    final exportedLabel = parsed.exportedAt == null
        ? null
        : formatLong(parsed.exportedAt!.toLocal());

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: Theme.of(c).colorScheme.error,
        ),
        title: const Text('Timpa data sekarang?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('File: ${parsed!.fileName}'),
            if (exportedLabel != null) Text('Tanggal backup: $exportedLabel'),
            Text(
              'Isi backup: ${parsed.cycles.length} riwayat siklus, '
              '${parsed.dailies.length} catatan harian.',
            ),
            const SizedBox(height: 12),
            Text(
              'Data yang tersimpan sekarang ($currentCycles riwayat siklus, '
              '$currentDailies catatan harian) akan ditimpa seluruhnya oleh '
              'data dari file import ini.',
              style: TextStyle(
                color: Theme.of(c).colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Timpa & Pulihkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await service.applyBackup(parsed);
      ref.invalidate(cycleLogsProvider);
      ref.invalidate(dailyLogsProvider);
      ref.invalidate(settingsProvider);
      if (context.mounted) {
        _snack(
          context,
          'Backup berhasil dipulihkan (${parsed.cycles.length} siklus, '
          '${parsed.dailies.length} catatan harian).',
        );
      }
    } catch (e) {
      if (context.mounted) _snack(context, 'Gagal memulihkan backup: $e');
    }
  }

  Future<void> _toggleAppLock(
      BuildContext context, WidgetRef ref, bool enable) async {
    final notifier = ref.read(settingsProvider.notifier);
    if (!enable) {
      await notifier.update((s) => s.copyWith(appLockEnabled: false));
      return;
    }
    final supported = await AppLockService.instance.isSupported();
    if (!supported) {
      if (context.mounted) {
        _snack(context,
            'Perangkat ini tidak mendukung kunci biometrik atau PIN layar.');
      }
      return;
    }
    final ok = await AppLockService.instance.authenticate(
      reason: 'Verifikasi untuk mengaktifkan Kunci Aplikasi Mera',
    );
    if (!ok) {
      if (context.mounted) {
        _snack(context, 'Autentikasi dibatalkan. Kunci Aplikasi belum aktif.');
      }
      return;
    }
    await notifier.update((s) => s.copyWith(appLockEnabled: true));
    if (context.mounted) _snack(context, 'Kunci Aplikasi aktif.');
  }

  Future<void> _deleteAllData(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(
          Icons.delete_forever_rounded,
          color: Theme.of(c).colorScheme.error,
        ),
        title: const Text('Hapus semua data?'),
        content: const Text(
          'Seluruh riwayat siklus, catatan gejala harian, dan pengaturan akan '
          'dihapus secara permanen dari perangkat ini dan tidak bisa dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(c).colorScheme.error,
              foregroundColor: Theme.of(c).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Hapus Permanen'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await Hive.box<CycleLog>(AppConstants.cycleLogsBox).clear();
    await Hive.box<DailyLog>(AppConstants.dailyLogsBox).clear();
    await Hive.box<UserSettings>(AppConstants.userSettingsBox).clear();

    ref.read(cycleLogsProvider.notifier).reload();
    ref.read(dailyLogsProvider.notifier).reload();
    ref.read(settingsProvider.notifier).reload();

    if (context.mounted) {
      _snack(context, 'Semua data telah dihapus.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _SectionCard(
            icon: Icons.palette_outlined,
            title: 'Tampilan',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mode standar mengikuti tema HP, atau pilih mode favoritmu.',
                  style:
                      text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: 'system',
                        icon: Icon(Icons.brightness_auto_rounded, size: 18),
                        label: Text('Sistem'),
                      ),
                      ButtonSegment(
                        value: 'light',
                        icon: Icon(Icons.light_mode_rounded, size: 18),
                        label: Text('Terang'),
                      ),
                      ButtonSegment(
                        value: 'dark',
                        icon: Icon(Icons.dark_mode_rounded, size: 18),
                        label: Text('Gelap'),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (s) => notifier
                        .update((cur) => cur.copyWith(themeMode: s.first)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            icon: Icons.tune_rounded,
            title: 'Siklus Default',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Panjang siklus', style: text.bodyMedium),
                    Text(
                      '${settings.defaultCycleLength} hari',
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
                  value: settings.defaultCycleLength.toDouble(),
                  label: '${settings.defaultCycleLength}',
                  onChanged: (v) => notifier.update(
                      (s) => s.copyWith(defaultCycleLength: v.round())),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Durasi haid', style: text.bodyMedium),
                    Text(
                      '${settings.defaultPeriodLength} hari',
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
                  value: settings.defaultPeriodLength.toDouble(),
                  label: '${settings.defaultPeriodLength}',
                  onChanged: (v) => notifier.update(
                      (s) => s.copyWith(defaultPeriodLength: v.round())),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            icon: Icons.notifications_none_rounded,
            title: 'Pengingat',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pengingat haid'),
                  subtitle: const Text('Notifikasi sebelum perkiraan haid'),
                  value: settings.reminderEnabled,
                  onChanged: (v) async {
                    if (v) {
                      final granted =
                          await NotificationService.instance.requestPermission();
                      if (!granted && context.mounted) {
                        _snack(context,
                            'Izin notifikasi belum diberikan. Aktifkan di pengaturan sistem.');
                      }
                    }
                    await notifier
                        .update((s) => s.copyWith(reminderEnabled: v));
                  },
                ),
                if (settings.reminderEnabled) ...[
                  const SizedBox(height: 8),
                  Text('Ingatkan sebelum haid',
                      style: text.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: [
                        for (var d = 1; d <= 5; d++)
                          ButtonSegment(value: d, label: Text('H-$d')),
                      ],
                      selected: {settings.reminderDaysBefore},
                      onSelectionChanged: (s) => notifier.update(
                          (cur) => cur.copyWith(reminderDaysBefore: s.first)),
                    ),
                  ),
                ],
                const Divider(height: 24),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pengingat masa subur'),
                  subtitle: const Text('Notifikasi saat memasuki jendela subur'),
                  value: settings.fertileReminderEnabled,
                  onChanged: (v) async {
                    if (v) {
                      final granted =
                          await NotificationService.instance.requestPermission();
                      if (!granted && context.mounted) {
                        _snack(context,
                            'Izin notifikasi belum diberikan. Aktifkan di pengaturan sistem.');
                      }
                    }
                    await notifier.update(
                        (s) => s.copyWith(fertileReminderEnabled: v));
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Samarkan teks notifikasi'),
                  subtitle: const Text(
                      'Tampilkan pesan umum di layar kunci demi privasi'),
                  value: settings.discreetNotifications,
                  onChanged: (v) => notifier
                      .update((s) => s.copyWith(discreetNotifications: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            icon: Icons.shield_outlined,
            title: 'Data & Privasi',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Kunci Aplikasi (Sidik Jari / PIN)'),
                  subtitle: const Text(
                      'Minta verifikasi saat aplikasi dibuka atau kembali'),
                  value: settings.appLockEnabled,
                  onChanged: (v) => _toggleAppLock(context, ref, v),
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _saveToDevice(context, ref),
                        icon: const Icon(Icons.save_alt_rounded),
                        label: const Text('Simpan Backup'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Bagikan file backup',
                      style: IconButton.styleFrom(
                        minimumSize: const Size(52, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: () => _export(context, ref),
                      icon: const Icon(Icons.share_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _import(context, ref),
                    icon: const Icon(Icons.folder_open_rounded),
                    label: const Text('Import Backup (JSON)'),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.lock_outline_rounded,
                        size: 16, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Semua data tersimpan lokal hanya di perangkat ini (offline-first).',
                        style: text.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.policy_outlined, color: scheme.primary),
                  title: const Text('Kebijakan Privasi & Ketentuan'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showPrivacyPolicySheet(context),
                ),
                const Divider(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                      side: BorderSide(
                          color: scheme.error.withValues(alpha: 0.65)),
                    ),
                    onPressed: () => _deleteAllData(context, ref),
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: const Text('Hapus Semua Data'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style:
                      text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}
