import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/core/services/alarm_audio_service.dart';
import 'package:napnap/core/services/location_service.dart';
import 'package:napnap/core/services/notification_service.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';
import 'package:napnap/features/settings/presentation/providers/settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _alarmsStorageKey = 'napnap_saved_alarms_v1';
const _settingsStorageKey = 'napnap_settings_v1';
const activeRingingStorageKey = 'napnap_active_ringing_v1';

/// Background foreground-service untuk pemantauan geofence saat layar mati atau aplikasi di latar belakang.
class BackgroundTrackingService {
  BackgroundTrackingService._();

  static bool _initialized = false;

  static bool get isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static Future<void> initialize() async {
    if (!isSupportedPlatform || _initialized) return;

    await NotificationService().initialize();
    final service = FlutterBackgroundService();

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: AppConstants.trackingChannelId,
        initialNotificationTitle: AppConstants.appName,
        initialNotificationContent: 'Memantau lokasi alarm aktif...',
        foregroundServiceNotificationId: 888,
        foregroundServiceTypes: [AndroidForegroundType.location],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
    _initialized = true;
  }

  /// Menyalakan/mematikan service sesuai ada tidaknya alarm aktif, lalu memuat ulang konfigurasi.
  static Future<void> syncServiceState({required bool hasActiveAlarms}) async {
    if (!isSupportedPlatform) return;
    try {
      await initialize();
      final service = FlutterBackgroundService();
      final running = await service.isRunning();

      if (hasActiveAlarms) {
        if (!running) {
          await service.startService();
        } else {
          service.invoke('reloadConfig');
        }
      } else if (running) {
        service.invoke('stopService');
      }
    } catch (_) {}
  }

  static void setForegroundState(bool isForeground) {
    if (!isSupportedPlatform || !_initialized) return;
    try {
      FlutterBackgroundService().invoke(
        'appLifecycle',
        {'foreground': isForeground},
      );
    } catch (_) {}
  }

  static void stopAlarmAudio() {
    if (!isSupportedPlatform || !_initialized) return;
    try {
      FlutterBackgroundService().invoke('stopAlarm');
    } catch (_) {}
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();
    return true;
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) {
    DartPluginRegistrant.ensureInitialized();

    final notificationService = NotificationService();
    final audioService = AlarmAudioService();
    final locationService = LocationService();

    var isAppForeground = true;
    var isBackgroundRinging = false;
    StreamSubscription<Position>? positionSub;

    Future<List<LocationAlarm>> loadAlarms(SharedPreferences prefs) async {
      await prefs.reload();
      final raw = prefs.getString(_alarmsStorageKey);
      if (raw == null) return const [];
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        return decoded
            .map((e) => LocationAlarm.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        return const [];
      }
    }

    Future<AppSettings> loadSettings(SharedPreferences prefs) async {
      await prefs.reload();
      final raw = prefs.getString(_settingsStorageKey);
      if (raw == null) return const AppSettings();
      try {
        return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        return const AppSettings();
      }
    }

    Future<void> disableAlarmInPrefs(
      SharedPreferences prefs,
      String alarmId,
    ) async {
      final alarms = await loadAlarms(prefs);
      final updated = [
        for (final a in alarms)
          if (a.id == alarmId) a.copyWith(isEnabled: false) else a,
      ];
      await prefs.setString(
        _alarmsStorageKey,
        jsonEncode(updated.map((a) => a.toJson()).toList()),
      );
    }

    Future<void> startOrRestartTracking() async {
      await positionSub?.cancel();
      final prefs = await SharedPreferences.getInstance();
      final settings = await loadSettings(prefs);
      final accuracy = locationService.mapAccuracySetting(settings.gpsAccuracy);
      final distanceFilter = settings.batterySaverMode ? 25 : 10;

      positionSub = locationService
          .watchPosition(accuracy: accuracy, distanceFilterMeters: distanceFilter)
          .listen((pos) async {
        final alarms = await loadAlarms(prefs);
        final activeAlarms = alarms.where((a) => a.isEnabled).toList();

        if (activeAlarms.isEmpty) {
          if (service is AndroidServiceInstance) {
            await service.setForegroundNotificationInfo(
              title: AppConstants.appName,
              content: 'Tidak ada alarm aktif',
            );
          }
          return;
        }

        double? nearestMeters;
        LocationAlarm? triggeredAlarm;
        double triggeredDistance = 0;

        for (final alarm in activeAlarms) {
          final distance = locationService.distanceBetween(
            startLat: pos.latitude,
            startLng: pos.longitude,
            endLat: alarm.latitude,
            endLng: alarm.longitude,
          );
          if (nearestMeters == null || distance < nearestMeters) {
            nearestMeters = distance;
          }
          if (triggeredAlarm == null && distance <= alarm.radiusMeters) {
            triggeredAlarm = alarm;
            triggeredDistance = distance;
          }
        }

        if (service is AndroidServiceInstance && nearestMeters != null) {
          await service.setForegroundNotificationInfo(
            title: AppConstants.appName,
            content:
                'Memantau ${activeAlarms.length} alarm • Terdekat ${LocationService.formatDistance(nearestMeters)}',
          );
        }

        if (triggeredAlarm != null && !isAppForeground && !isBackgroundRinging) {
          isBackgroundRinging = true;
          final currentSettings = await loadSettings(prefs);
          await disableAlarmInPrefs(prefs, triggeredAlarm.id);
          await prefs.setString(
            activeRingingStorageKey,
            jsonEncode({
              'alarmId': triggeredAlarm.id,
              'distance': triggeredDistance,
              'triggeredAt': DateTime.now().millisecondsSinceEpoch,
            }),
          );
          await notificationService.showAlarmNotification(triggeredAlarm);
          await audioService.startAlarm(
            ringtone: triggeredAlarm.ringtone,
            durationLabel: triggeredAlarm.duration,
            vibrate: currentSettings.vibrateOnAlarm,
            gradualVolume: currentSettings.gradualVolume,
            onAutoStop: () async {
              isBackgroundRinging = false;
              await prefs.remove(activeRingingStorageKey);
            },
          );
          service.invoke('backgroundAlarmTriggered', {
            'alarmId': triggeredAlarm.id,
            'distance': triggeredDistance,
          });
        }
      });
    }

    notificationService.initialize();
    startOrRestartTracking();

    service.on('appLifecycle').listen((event) {
      isAppForeground = (event?['foreground'] as bool?) ?? true;
    });

    service.on('reloadConfig').listen((_) {
      startOrRestartTracking();
    });

    service.on('stopAlarm').listen((_) async {
      isBackgroundRinging = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(activeRingingStorageKey);
      await audioService.stopAlarm();
    });

    service.on('stopService').listen((_) async {
      await positionSub?.cancel();
      await audioService.stopAlarm();
      audioService.dispose();
      service.stopSelf();
    });
  }
}
