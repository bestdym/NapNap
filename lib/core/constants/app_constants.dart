/// Konstanta global untuk aplikasi NapNap.
class AppConstants {
  AppConstants._();

  static const String appName = 'NapNap';

  /// OpenStreetMap tile URL template.
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// User-Agent package identifier untuk permintaan tile OpenStreetMap.
  static const String osmUserAgentPackageName = 'com.napnap.napnap';

  /// Default koordinat awal peta (Jakarta, Indonesia).
  static const double defaultLatitude = -6.2088;
  static const double defaultLongitude = 106.8456;
  static const double defaultZoom = 15.0;

  /// Radius geofence default dalam meter.
  static const double defaultAlarmRadiusMeters = 500.0;
  static const double minAlarmRadiusMeters = 100.0;
  static const double maxAlarmRadiusMeters = 5000.0;

  /// Android Notification Channel IDs.
  static const String alarmChannelId = 'napnap_alarm_channel';
  static const String alarmChannelName = 'Location Alarms';
  static const String trackingChannelId = 'napnap_tracking_channel';
  static const String trackingChannelName = 'Background Location Tracking';
}
