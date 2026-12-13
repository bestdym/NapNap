import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:napnap/core/constants/app_constants.dart';

final geocodingServiceProvider = Provider<GeocodingService>(
  (ref) => GeocodingService(),
);

class PlaceSearchResult {
  const PlaceSearchResult({
    required this.shortName,
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });

  final String shortName;
  final String displayName;
  final double latitude;
  final double longitude;
}

/// Pencarian lokasi (forward & reverse geocoding) menggunakan OpenStreetMap Nominatim.
class GeocodingService {
  static const _headers = {
    'User-Agent': '${AppConstants.osmUserAgentPackageName}/1.0',
    'Accept-Language': 'id,en',
  };

  Future<List<PlaceSearchResult>> searchPlaces(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': trimmed,
        'format': 'json',
        'limit': '6',
        'addressdetails': '1',
        'countrycodes': 'id',
      });

      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return const [];

      final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
      return data.map((item) {
        final map = item as Map<String, dynamic>;
        final displayName = (map['display_name'] as String?) ?? trimmed;
        final name = (map['name'] as String?)?.trim();
        final shortName = (name != null && name.isNotEmpty)
            ? name
            : displayName.split(',').first.trim();

        return PlaceSearchResult(
          shortName: shortName,
          displayName: displayName,
          latitude: double.parse(map['lat'].toString()),
          longitude: double.parse(map['lon'].toString()),
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<String?> reverseGeocode(double latitude, double longitude) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': latitude.toStringAsFixed(6),
        'lon': longitude.toStringAsFixed(6),
        'format': 'json',
        'zoom': '17',
      });

      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) return null;

      final map = jsonDecode(response.body) as Map<String, dynamic>;
      final name = (map['name'] as String?)?.trim();
      if (name != null && name.isNotEmpty) return name;

      final address = map['address'] as Map<String, dynamic>?;
      if (address != null) {
        final road = address['road'] as String?;
        final suburb = address['suburb'] as String? ??
            address['village'] as String? ??
            address['neighbourhood'] as String?;
        if (road != null && suburb != null) return '$road, $suburb';
        if (road != null) return road;
        if (suburb != null) return suburb;
      }

      final displayName = map['display_name'] as String?;
      if (displayName != null && displayName.isNotEmpty) {
        return displayName.split(',').take(2).join(', ').trim();
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
