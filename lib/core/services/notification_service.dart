import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../features/settings/data/user_settings.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const _periodBaseId = 100;
  static const _fertileBaseId = 200;
  static const _slots = 3;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(settings);
      _ready = true;
    } catch (e) {
      debugPrint('NotificationService.init gagal: $e');
    }
  }

  /// Meminta izin notifikasi (Android 13+ & iOS). Mengembalikan true jika diizinkan.
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return false;
  }

  /// Menjadwalkan ulang pengingat haid & masa subur.
  Future<void> syncReminders({
    required List<DateTime> upcomingPeriods,
    required List<DateTime> upcomingFertileStarts,
    required UserSettings settings,
  }) async {
    if (!_ready) return;
    try {
      for (var i = 0; i < _slots; i++) {
        await _plugin.cancel(_periodBaseId + i);
        await _plugin.cancel(_fertileBaseId + i);
      }

      final now = DateTime.now();
      final discreet = settings.discreetNotifications;

      if (settings.reminderEnabled) {
        var slot = 0;
        for (final period in upcomingPeriods) {
          if (slot >= _slots) break;
          final target = DateTime(period.year, period.month,
              period.day - settings.reminderDaysBefore, 9);
          if (!target.isAfter(now)) continue;
          await _schedule(
            id: _periodBaseId + slot,
            when: target,
            title: discreet ? 'Mera' : 'Haid segera datang',
            body: discreet
                ? 'Ada pengingat harian untukmu. Buka Mera untuk detail.'
                : 'Perkiraan haid dalam ${settings.reminderDaysBefore} hari. Siapkan kebutuhanmu ya.',
            channelId: 'mera_reminder',
            channelName: 'Pengingat Haid',
            channelDesc: 'Pengingat sebelum perkiraan haid',
          );
          slot++;
        }
      }

      if (settings.fertileReminderEnabled) {
        var slot = 0;
        for (final start in upcomingFertileStarts) {
          if (slot >= _slots) break;
          final target = DateTime(start.year, start.month, start.day, 9);
          if (!target.isAfter(now)) continue;
          await _schedule(
            id: _fertileBaseId + slot,
            when: target,
            title: discreet ? 'Mera' : 'Masa subur dimulai',
            body: discreet
                ? 'Ada pembaruan catatan siklusmu di Mera.'
                : 'Hari ini memasuki perkiraan jendela masa suburmu.',
            channelId: 'mera_fertile_reminder',
            channelName: 'Pengingat Masa Subur',
            channelDesc: 'Pengingat saat memasuki perkiraan masa subur',
          );
          slot++;
        }
      }
    } catch (e) {
      debugPrint('NotificationService.syncReminders gagal: $e');
    }
  }

  Future<void> _schedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required String channelDesc,
  }) async {
    final tzWhen = tz.TZDateTime.from(when, tz.UTC);
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tzWhen,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}
