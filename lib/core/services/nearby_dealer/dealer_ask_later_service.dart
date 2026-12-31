import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DealerAskLaterService {
  static const double radius = 100.0;

  static String _key(String userId) =>
      'nearby_dealer_ask_later_$userId';

  static String _today() {
    final now = DateTime.now();

    return '${now.year}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  static Future<List<Map<String, dynamic>>> _read(
    String userId,
    String date,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final raw = prefs.getString(_key(userId));

    if (raw == null || raw.isEmpty) {
      return [];
    }

    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .where((e) => e['date'] == date)
        .toList();
  }

  static bool _matches(
    Map<String, dynamic> item,
    double latitude,
    double longitude,
  ) {
    final distance = Geolocator.distanceBetween(
      latitude,
      longitude,
      (item['latitude'] as num).toDouble(),
      (item['longitude'] as num).toDouble(),
    );

    return distance <= radius;
  }

  static Future<bool> isLocationSkipped({
    required String userId,
    required double latitude,
    required double longitude,
  }) async {
    final locations = await _read(userId, _today());

    final skipped = locations.any(
      (item) => _matches(item, latitude, longitude),
    );

    debugPrint('[ASK LATER] Skipped: $skipped');

    return skipped;
  }

  static Future<void> saveLocation({
    required String userId,
    required double latitude,
    required double longitude,
  }) async {
    final date = _today();

    final locations = await _read(userId, date);

    if (locations.any(
      (item) => _matches(item, latitude, longitude),
    )) {
      return;
    }

    locations.add({
      'latitude': latitude,
      'longitude': longitude,
      'date': date,
    });

    final prefs = await SharedPreferences.getInstance();

    final saved = await prefs.setString(
      _key(userId),
      jsonEncode(locations),
    );

    if (!saved) {
      throw StateError('Unable to save Ask Later location');
    }

    debugPrint('[ASK LATER] Saved for $date');
  }
}