import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Konstanta global untuk aplikasi NapNap.
class AppConstants {
  AppConstants._();

  static const String appName = 'Nap Nap';
  static const String appVersion = 'v1.0.0';

  /// API key Carto Basemaps dari file `.env` (fallback ke --dart-define jika ada).
  static String get cartoApiKey {
    if (dotenv.isInitialized) {
      final envKey = dotenv.env['CARTO_API_KEY']?.trim() ?? '';
      if (envKey.isNotEmpty) return envKey;
    }
    return const String.fromEnvironment('CARTO_API_KEY');
  }

  /// CartoDB Voyager tile URL (tampilan peta terang & bersih seperti mockup).
  static String get osmTileUrl {
    final key = cartoApiKey;
    return key.isEmpty
        ? 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png'
        : 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png?key=$key';
  }

  /// User-Agent package identifier untuk permintaan tile peta.
  static const String osmUserAgentPackageName = 'com.napnap.napnap';

  /// Default koordinat awal peta (Jakarta, Indonesia).
  static const double defaultLatitude = -6.2088;
  static const double defaultLongitude = 106.8456;
  static const double defaultZoom = 14.5;

  /// Radius geofence default dalam meter (sesuai desain 50 m – 1.000 m).
  static const double defaultAlarmRadiusMeters = 230.0;
  static const double minAlarmRadiusMeters = 50.0;
  static const double maxAlarmRadiusMeters = 1000.0;

  /// Pilihan nada dering & durasi default.
  static const List<String> ringtoneOptions = [
    'Morning Sunshine',
    'Twinkle Little Star',
    'Nada Kustom',
  ];

  static const List<String> durationOptions = [
    '1 Menit',
    '2 Menit',
    '5 Menit',
    'Lainnya',
  ];

  static const List<String> gpsAccuracyOptions = [
    'Tinggi (GPS Akurat)',
    'Seimbang (Hemat Daya)',
    'Rendah (Hemat Maksimal)',
  ];

  /// Android Notification Channel IDs.
  static const String alarmChannelId = 'napnap_alarm_channel';
  static const String alarmChannelName = 'Location Alarms';
  static const String trackingChannelId = 'napnap_tracking_channel';
  static const String trackingChannelName = 'Background Location Tracking';
}
