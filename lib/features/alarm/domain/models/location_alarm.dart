/// Model data utama untuk alarm berbasis lokasi.
class LocationAlarm {
  const LocationAlarm({
    required this.id,
    required this.title,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    this.isEnabled = true,
  });

  final String id;
  final String title;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final bool isEnabled;

  LocationAlarm copyWith({
    String? id,
    String? title,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    bool? isEnabled,
  }) {
    return LocationAlarm(
      id: id ?? this.id,
      title: title ?? this.title,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'latitude': latitude,
        'longitude': longitude,
        'radiusMeters': radiusMeters,
        'isEnabled': isEnabled,
      };

  factory LocationAlarm.fromJson(Map<String, dynamic> json) {
    return LocationAlarm(
      id: json['id'] as String,
      title: json['title'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      radiusMeters: (json['radiusMeters'] as num).toDouble(),
      isEnabled: json['isEnabled'] as bool? ?? true,
    );
  }
}
