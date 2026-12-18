import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);

/// Service notifikasi lokal untuk pemicu alarm & status tracking latar belakang.
class NotificationService {
  static const String dismissActionId = 'dismiss_alarm';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  void Function(String? alarmId)? _onDismissAction;

  FlutterLocalNotificationsPlugin get plugin => _plugin;

  void setOnDismissAction(void Function(String? alarmId)? handler) {
    _onDismissAction = handler;
  }

  static bool get _isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> initialize() async {
    if (!_isSupportedPlatform || _initialized) return;

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          if (response.actionId == dismissActionId ||
              response.payload != null) {
            _onDismissAction?.call(response.payload);
          }
        },
      );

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

      // Channel untuk foreground service pemantauan lokasi di latar belakang.
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          AppConstants.trackingChannelId,
          AppConstants.trackingChannelName,
          description: 'Menjaga pemantauan GPS tetap aktif saat layar mati',
          importance: Importance.low,
          playSound: false,
          enableVibration: false,
        ),
      );

      _initialized = true;
    } catch (_) {}
  }

  Future<void> showAlarmNotification(LocationAlarm alarm) async {
    if (!_isSupportedPlatform) return;
    try {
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
          actions: [
            AndroidNotificationAction(
              dismissActionId,
              'Matikan Alarm',
              showsUserInterface: true,
              cancelNotification: true,
            ),
          ],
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
        payload: alarm.id,
      );
    } catch (_) {}
  }

  Future<void> cancelAlarmNotification(String alarmId) async {
    if (!_isSupportedPlatform || !_initialized) return;
    try {
      await _plugin.cancel(id: alarmId.hashCode & 0x7FFFFFFF);
    } catch (_) {}
  }
}
