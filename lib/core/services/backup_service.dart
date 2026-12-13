import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/cycle/data/cycle_log.dart';
import '../../features/insight/data/daily_log_model.dart';
import '../../features/settings/data/user_settings.dart';
import '../constants/app_constants.dart';

class ParsedBackup {
  const ParsedBackup({
    required this.fileName,
    required this.exportedAt,
    required this.cycles,
    required this.dailies,
    required this.settings,
  });

  final String fileName;
  final DateTime? exportedAt;
  final List<CycleLog> cycles;
  final List<DailyLog> dailies;
  final UserSettings settings;
}

class BackupService {
  BackupService({
    required this.cycleBox,
    required this.dailyBox,
    required this.settingsBox,
  });

  final Box<CycleLog> cycleBox;
  final Box<DailyLog> dailyBox;
  final Box<UserSettings> settingsBox;

  static const _version = 1;

  String buildJson() => const JsonEncoder.withIndent('  ').convert({
        'app': 'mera',
        'version': _version,
        'exportedAt': DateTime.now().toIso8601String(),
        'cycleLogs': cycleBox.values.map((e) => e.toJson()).toList(),
        'dailyLogs': dailyBox.values.map((e) => e.toJson()).toList(),
        'settings':
            (settingsBox.get(AppConstants.settingsKey) ?? const UserSettings())
                .toJson(),
      });

  String _defaultFileName() {
    final stamp = DateTime.now().toIso8601String().split('T').first;
    return 'mera_backup_$stamp.json';
  }

  /// Menyimpan file backup langsung ke penyimpanan perangkat lewat dialog sistem (SAF).
  /// Mengembalikan path/nama file jika berhasil, atau null jika dibatalkan.
  Future<String?> saveToDevice() async {
    final fileName = _defaultFileName();
    final bytes = utf8.encode(buildJson());
    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Simpan Backup Mera',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: const ['json'],
      bytes: bytes,
    );
    if (savedPath == null) return null;
    // Di desktop/non-SAF, saveFile mengembalikan path tanpa menulis bytes secara otomatis.
    if (!Platform.isAndroid && !Platform.isIOS) {
      await File(savedPath).writeAsBytes(bytes);
    }
    return savedPath;
  }

  /// Menulis file backup ke direktori sementara lalu membuka share sheet.
  Future<void> exportAndShare() async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${_defaultFileName()}');
    await file.writeAsString(buildJson());
    await Share.shareXFiles([XFile(file.path)], text: 'Backup data Mera');
  }

  /// Memilih file JSON lalu memvalidasi isinya tanpa menimpa data terlebih dahulu.
  /// Menggunakan [FileType.any] agar file `.json` selalu bisa dipilih di semua
  /// file manager Android (termasuk MIUI/Xiaomi).
  /// Mengembalikan null jika dibatalkan; melempar [FormatException] jika tidak valid.
  Future<ParsedBackup?> pickAndValidateBackup() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.single;
    final String source;
    if (picked.bytes != null && picked.bytes!.isNotEmpty) {
      source = utf8.decode(picked.bytes!, allowMalformed: false);
    } else if (picked.path != null && picked.path!.isNotEmpty) {
      source = await File(picked.path!).readAsString();
    } else {
      throw const FormatException('File tidak dapat dibaca.');
    }
    return parseAndValidateJson(source, fileName: picked.name);
  }

  ParsedBackup parseAndValidateJson(
    String source, {
    String fileName = 'backup.json',
  }) {
    final cleaned = source.replaceFirst('\uFEFF', '').trim();
    final Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(cleaned);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Format JSON tidak valid.');
      }
      data = decoded;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('File bukan JSON yang valid.');
    }

    if (data['app'] != 'mera') {
      throw const FormatException('File ini bukan backup dari aplikasi Mera.');
    }
    final version = data['version'];
    if (version is! int || version < 1 || version > _version) {
      throw const FormatException('Versi file backup tidak didukung.');
    }
    if (data['cycleLogs'] is! List) {
      throw const FormatException('Data riwayat siklus tidak ditemukan.');
    }

    final List<CycleLog> cycles;
    final List<DailyLog> dailies;
    final UserSettings settings;
    final DateTime? exportedAt;
    try {
      exportedAt = data['exportedAt'] is String
          ? DateTime.tryParse(data['exportedAt'] as String)
          : null;
      cycles = (data['cycleLogs'] as List)
          .map((e) => CycleLog.fromJson(e as Map<String, dynamic>))
          .toList();
      for (final c in cycles) {
        if (c.id.trim().isEmpty) {
          throw const FormatException('Ada riwayat siklus tanpa ID.');
        }
        if (c.endDate != null && c.endDate!.isBefore(c.startDate)) {
          throw const FormatException(
              'Ada riwayat siklus dengan tanggal selesai sebelum tanggal mulai.');
        }
      }
      dailies = (data['dailyLogs'] as List? ?? const [])
          .map((e) => DailyLog.fromJson(e as Map<String, dynamic>))
          .toList();
      settings = UserSettings.fromJson(
          (data['settings'] as Map<String, dynamic>?) ?? const {});
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException(
          'Struktur isi file backup rusak atau tidak lengkap.');
    }

    return ParsedBackup(
      fileName: fileName,
      exportedAt: exportedAt,
      cycles: cycles,
      dailies: dailies,
      settings: settings,
    );
  }

  /// Menimpa seluruh data lokal dengan hasil backup yang sudah tervalidasi.
  Future<void> applyBackup(ParsedBackup backup) async {
    await cycleBox.clear();
    await dailyBox.clear();
    await cycleBox.putAll({for (final c in backup.cycles) c.id: c});
    await dailyBox.putAll({for (final d in backup.dailies) d.dateKey: d});
    await settingsBox.put(AppConstants.settingsKey, backup.settings);
    await cycleBox.flush();
    await dailyBox.flush();
    await settingsBox.flush();
  }
}
