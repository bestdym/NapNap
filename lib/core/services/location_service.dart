import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

final locationServiceProvider = Provider<LocationService>(
  (ref) => LocationService(),
);

enum LocationAccessStatus {
  granted,
  denied,
  deniedForever,
  serviceDisabled,
}

/// Service pembungkus Geolocator untuk posisi terkini, stream GPS, dan kalkulasi jarak.
class LocationService {
  Future<LocationAccessStatus> ensureLocationAccess() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationAccessStatus.serviceDisabled;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      return LocationAccessStatus.denied;
    }

    if (permission == LocationPermission.deniedForever) {
      return LocationAccessStatus.deniedForever;
    }

    return LocationAccessStatus.granted;
  }

  LocationAccuracy mapAccuracySetting(String setting) {
    if (setting.startsWith('Tinggi')) {
      return LocationAccuracy.best;
    }
    if (setting.startsWith('Rendah')) {
      return LocationAccuracy.low;
    }
    // Gunakan high agar GPS_PROVIDER (termasuk Set Location di Android Emulator) selalu terbaca.
    return LocationAccuracy.high;
  }

  /// Mengambil posisi terakhir yang tersimpan di perangkat (instan, khusus mobile).
  Future<Position?> getLastKnownPosition() async {
    if (kIsWeb) return null;
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (_) {
      return null;
    }
  }

  /// Mengambil posisi terkini dengan timeout agar tidak hang di dalam ruangan,
  /// lalu fallback ke LocationManager (GPS langsung) / akurasi rendah jika perlu.
  Future<Position> getCurrentPosition({
    LocationAccuracy accuracy = LocationAccuracy.high,
  }) async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: !kIsWeb && Platform.isAndroid
            ? AndroidSettings(
                accuracy: accuracy,
                timeLimit: const Duration(seconds: 6),
              )
            : LocationSettings(
                accuracy: accuracy,
                timeLimit: const Duration(seconds: 6),
              ),
      );
    } catch (_) {
      if (!kIsWeb && Platform.isAndroid) {
        return Geolocator.getCurrentPosition(
          locationSettings: AndroidSettings(
            accuracy: LocationAccuracy.high,
            forceLocationManager: true,
            timeLimit: const Duration(seconds: 6),
          ),
        );
      }
      return Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 6),
        ),
      );
    }
  }

  Stream<Position> watchPosition({
    LocationAccuracy accuracy = LocationAccuracy.high,
    int distanceFilterMeters = 15,
  }) {
    if (!kIsWeb && Platform.isAndroid) {
      return Geolocator.getPositionStream(
        locationSettings: AndroidSettings(
          accuracy: accuracy,
          distanceFilter: distanceFilterMeters,
          intervalDuration: const Duration(seconds: 2),
        ),
      );
    }
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilterMeters,
      ),
    );
  }

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  /// Menghitung jarak dalam meter antara dua titik koordinat.
  double distanceBetween({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }

  /// Format jarak menjadi teks ramah pengguna (mis. "180 m" atau "1,4 km").
  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    final km = (meters / 1000).toStringAsFixed(1).replaceAll('.', ',');
    return '$km km';
  }
}
