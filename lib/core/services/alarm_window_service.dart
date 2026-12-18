import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Jembatan ke Android Activity untuk menampilkan popup alarm di atas lock screen
/// dan mengecek izin Full-Screen Intent pada Android 14+.
class AlarmWindowService {
  AlarmWindowService._();

  static const MethodChannel _channel =
      MethodChannel('com.napnap.napnap/alarm_window');

  static bool get isAndroid => !kIsWeb && Platform.isAndroid;

  /// Mengaktifkan atau menonaktifkan flag lock-screen & keep-screen-on saat alarm berbunyi.
  static Future<void> setAlarmScreenFlags({required bool enabled}) async {
    if (!isAndroid) return;
    try {
      await _channel.invokeMethod<void>(
        'setAlarmScreenFlags',
        {'enabled': enabled},
      );
    } catch (_) {}
  }

  /// Mengecek apakah izin Full-Screen Intent (popup layar terkunci Android 14+) sudah aktif.
  static Future<bool> canUseFullScreenIntent() async {
    if (!isAndroid) return true;
    try {
      final result = await _channel.invokeMethod<bool>('canUseFullScreenIntent');
      return result ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Membuka halaman pengaturan izin Full-Screen Intent di Android.
  static Future<void> openFullScreenIntentSettings() async {
    if (!isAndroid) return;
    try {
      await _channel.invokeMethod<void>('openFullScreenIntentSettings');
    } catch (_) {}
  }
}
