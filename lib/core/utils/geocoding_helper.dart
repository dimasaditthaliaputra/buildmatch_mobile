import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;

class GeocodingHelper {
  GeocodingHelper._();

  /// Performs reverse geocoding.
  /// Tries the native Geocoding service first. If that fails (e.g. IO_ERROR),
  /// falls back to Nominatim (OpenStreetMap).
  static Future<String> reverseGeocode(double lat, double lng) async {
    debugPrint('[MAP] Reverse Geocode Start: $lat, $lng');
    final String fallbackAddress = 'Latitude: ${lat.toStringAsFixed(6)}, Longitude: ${lng.toStringAsFixed(6)}';

    if (lat < -90.0 || lat > 90.0 || lng < -180.0 || lng > 180.0) {
      debugPrint('[MAP] Invalid coordinates format: $lat, $lng');
      return fallbackAddress;
    }

    // 1. Try Native Geocoder first
    try {
      final List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng)
          .timeout(const Duration(seconds: 4));
      
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final List<String> addressParts = [];
        
        if (place.street != null && place.street!.isNotEmpty) {
          addressParts.add(place.street!);
        }
        if (place.subLocality != null && place.subLocality!.isNotEmpty) {
          addressParts.add(place.subLocality!);
        }
        if (place.locality != null && place.locality!.isNotEmpty) {
          addressParts.add(place.locality!);
        }
        if (place.subAdministrativeArea != null && place.subAdministrativeArea!.isNotEmpty) {
          addressParts.add(place.subAdministrativeArea!);
        }
        if (place.administrativeArea != null && place.administrativeArea!.isNotEmpty) {
          addressParts.add(place.administrativeArea!);
        }

        if (addressParts.isNotEmpty) {
          final address = addressParts.join(', ');
          debugPrint('[MAP] Reverse Geocode Success (Native): $address');
          return address;
        }
      }
    } catch (e) {
      debugPrint('[MAP] Native reverse geocoding failed: $e. Trying OSM Nominatim fallback...');
    }

    // 2. Try OSM Nominatim API Fallback
    try {
      final url = Uri.parse('https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&zoom=18&addressdetails=1');
      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'BuildMatchMobileApp/1.0.0 (contact: dimasaditthaliaputra@gmail.com)'
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final displayName = data['display_name'] as String?;
        if (displayName != null && displayName.isNotEmpty) {
          debugPrint('[MAP] Reverse Geocode Success (OSM): $displayName');
          return displayName;
        }
      }
    } catch (e) {
      debugPrint('[MAP] OSM Nominatim reverse geocoding failed: $e');
    }

    // 3. Ultimate Fallback
    debugPrint('[MAP] Reverse Geocode Fallback used: $fallbackAddress');
    return fallbackAddress;
  }

  /// Performs forward geocoding (searching location).
  /// Tries the native Geocoding service first. If that fails (e.g. IO_ERROR),
  /// falls back to Nominatim (OpenStreetMap).
  static Future<List<LocationResult>> searchLocation(String query) async {
    debugPrint('[MAP] Search Query: $query');
    
    // 1. Try Native Geocoder first
    try {
      final List<Location> locations = await locationFromAddress(query)
          .timeout(const Duration(seconds: 4));
      if (locations.isNotEmpty) {
        debugPrint('[MAP] Search Result Success (Native): ${locations.length} results');
        return locations.map((loc) => LocationResult(
          latitude: loc.latitude,
          longitude: loc.longitude,
          displayName: query,
        )).toList();
      }
    } catch (e) {
      debugPrint('[MAP] Native search location failed: $e. Trying OSM Nominatim fallback...');
    }

    // 2. Try OSM Nominatim API Fallback
    try {
      final url = Uri.parse('https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeComponent(query)}&limit=5');
      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'BuildMatchMobileApp/1.0.0 (contact: dimasaditthaliaputra@gmail.com)'
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        if (data.isNotEmpty) {
          final results = data.map((item) {
            final lat = double.tryParse(item['lat']?.toString() ?? '') ?? 0.0;
            final lon = double.tryParse(item['lon']?.toString() ?? '') ?? 0.0;
            final displayName = item['display_name'] as String? ?? query;
            return LocationResult(
              latitude: lat,
              longitude: lon,
              displayName: displayName,
            );
          }).toList();
          debugPrint('[MAP] Search Result Success (OSM): ${results.length} results');
          return results;
        }
      }
    } catch (e) {
      debugPrint('[MAP] OSM Nominatim search location failed: $e');
    }

    return [];
  }
}

class LocationResult {
  final double latitude;
  final double longitude;
  final String displayName;

  LocationResult({
    required this.latitude,
    required this.longitude,
    required this.displayName,
  });
}
