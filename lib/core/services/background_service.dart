import 'dart:ui';

import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:napnap/core/constants/app_constants.dart';

/// Konfigurasi kerangka awal background service untuk pemantauan geofence.
class BackgroundTrackingService {
  BackgroundTrackingService._();

  static Future<void> initialize() async {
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
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();
    return true;
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) {
    DartPluginRegistrant.ensureInitialized();

    service.on('stopService').listen((event) {
      service.stopSelf();
    });

    // TODO: Sambungkan stream GPS & pengecekan jarak terhadap daftar LocationAlarm aktif.
  }
}
