import 'dart:convert';

import 'package:flutter/foundation.dart';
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

/// Pencarian lokasi (forward & reverse geocoding) menggunakan Photon (Komoot)
/// dengan fallback ke OpenStreetMap Nominatim agar cepat dan andal.
class GeocodingService {
  static Map<String, String> get _headers => kIsWeb
      ? const {'Accept-Language': 'id,en'}
      : const {
          'User-Agent': '${AppConstants.osmUserAgentPackageName}/1.0',
          'Accept-Language': 'id,en',
        };

  Future<List<PlaceSearchResult>> searchPlaces(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    // Coba Photon terlebih dahulu (cepat & ramah autocomplete)
    final photonResults = await _searchWithPhoton(trimmed);
    if (photonResults.isNotEmpty) return photonResults;

    // Fallback ke Nominatim Indonesia
    return _searchWithNominatim(trimmed);
  }

  Future<List<PlaceSearchResult>> _searchWithPhoton(String query) async {
    try {
      final uri = Uri.https('photon.komoot.io', '/api/', {
        'q': query,
        'limit': '6',
        // Bias ke wilayah Indonesia (sekitar Jakarta)
        'lat': '-6.2088',
        'lon': '106.8456',
      });

      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final features = decoded['features'] as List<dynamic>? ?? const [];

      return features.map((item) {
        final feature = item as Map<String, dynamic>;
        final props = feature['properties'] as Map<String, dynamic>? ?? const {};
        final geom = feature['geometry'] as Map<String, dynamic>? ?? const {};
        final coords = geom['coordinates'] as List<dynamic>? ?? const [0, 0];

        final name = (props['name'] as String?)?.trim();
        final street = (props['street'] as String?)?.trim();
        final city = (props['city'] as String? ??
                props['county'] as String? ??
                props['state'] as String?)
            ?.trim();
        final country = (props['country'] as String?)?.trim();

        final shortName = (name != null && name.isNotEmpty)
            ? name
            : (street != null && street.isNotEmpty)
                ? street
                : (city ?? query);

        final parts = [
          if (name != null && name.isNotEmpty) name,
          if (street != null && street.isNotEmpty && street != name) street,
          if (city != null && city.isNotEmpty) city,
          if (country != null && country.isNotEmpty) country,
        ];

        return PlaceSearchResult(
          shortName: shortName,
          displayName: parts.isNotEmpty ? parts.join(', ') : shortName,
          longitude: (coords[0] as num).toDouble(),
          latitude: (coords[1] as num).toDouble(),
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<PlaceSearchResult>> _searchWithNominatim(String query) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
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
        final displayName = (map['display_name'] as String?) ?? query;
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
