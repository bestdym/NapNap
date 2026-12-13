import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);

/// Service notifikasi lokal untuk pemicu alarm & status tracking.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  FlutterLocalNotificationsPlugin get plugin => _plugin;

  Future<void> initialize() async {
    if (kIsWeb || _initialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings: initSettings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        AppConstants.alarmChannelId,
        AppConstants.alarmChannelName,
        description: 'Notifikasi saat mendekati lokasi alarm Nap Nap',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );

    _initialized = true;
  }

  Future<void> showAlarmNotification(LocationAlarm alarm) async {
    if (kIsWeb) return;
    await initialize();

    final body = alarm.note.isNotEmpty
        ? 'Anda sudah masuk radius ${alarm.radiusMeters.round()} m dari ${alarm.title}. Catatan: ${alarm.note}'
        : 'Anda sudah masuk radius ${alarm.radiusMeters.round()} m dari ${alarm.title}. Waktunya bangun!';

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        AppConstants.alarmChannelId,
        AppConstants.alarmChannelName,
        channelDescription: 'Notifikasi saat mendekati lokasi alarm Nap Nap',
        importance: Importance.max,
        priority: Priority.max,
        fullScreenIntent: true,
        category: AndroidNotificationCategory.alarm,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      ),
    );

    await _plugin.show(
      id: alarm.id.hashCode & 0x7FFFFFFF,
      title: 'Bangun! Dekat ${alarm.title}',
      body: body,
      notificationDetails: details,
    );
  }

  Future<void> cancelAlarmNotification(String alarmId) async {
    if (kIsWeb || !_initialized) return;
    await _plugin.cancel(id: alarmId.hashCode & 0x7FFFFFFF);
  }
}
