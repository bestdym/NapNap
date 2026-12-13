/// Model data utama untuk alarm berbasis lokasi.
class LocationAlarm {
  const LocationAlarm({
    required this.id,
    required this.title,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    this.isEnabled = true,
    this.ringtone = 'Morning Sunshine',
    this.duration = '2 Menit',
    this.note = '',
    this.colorValue = 0xFF1D4ED8,
  });

  final String id;
  final String title;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final bool isEnabled;
  final String ringtone;
  final String duration;
  final String note;
  final int colorValue;

  LocationAlarm copyWith({
    String? id,
    String? title,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    bool? isEnabled,
    String? ringtone,
    String? duration,
    String? note,
    int? colorValue,
  }) {
    return LocationAlarm(
      id: id ?? this.id,
      title: title ?? this.title,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      isEnabled: isEnabled ?? this.isEnabled,
      ringtone: ringtone ?? this.ringtone,
      duration: duration ?? this.duration,
      note: note ?? this.note,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'latitude': latitude,
        'longitude': longitude,
        'radiusMeters': radiusMeters,
        'isEnabled': isEnabled,
        'ringtone': ringtone,
        'duration': duration,
        'note': note,
        'colorValue': colorValue,
      };

  factory LocationAlarm.fromJson(Map<String, dynamic> json) {
    return LocationAlarm(
      id: json['id'] as String,
      title: json['title'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      radiusMeters: (json['radiusMeters'] as num).toDouble(),
      isEnabled: json['isEnabled'] as bool? ?? true,
      ringtone: json['ringtone'] as String? ?? 'Morning Sunshine',
      duration: json['duration'] as String? ?? '2 Menit',
      note: json['note'] as String? ?? '',
      colorValue: json['colorValue'] as int? ?? 0xFF1D4ED8,
    );
  }
}
