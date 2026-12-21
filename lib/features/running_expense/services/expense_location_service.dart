import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class ExpenseLocation {

  final double lat;
  final double long;
  final String geoaddress;

  const ExpenseLocation({
    required this.lat,
    required this.long,
    required this.geoaddress,
  });
}

class ExpenseLocationService {

  static String formatAddress(Placemark place) {
    final street = place.street?.trim() ?? '';
    final country = place.country?.trim().toLowerCase() ?? '';
    final parts = street.split(',').map((part) => part.trim()).toList();
    final seen = <String>{};

    // Some geocoders put the entire formatted address in street.
    final complete = parts.length >= 3 &&
        country.isNotEmpty &&
        parts.last.toLowerCase() == country;
    final fields = [
      if (!complete) place.name,
      ...parts,
      if (!complete) ...[
        place.subLocality,
        place.locality,
        place.subAdministrativeArea,
        place.administrativeArea,
        place.postalCode,
        place.country,
      ],
    ];
    return fields
        .whereType<String>()
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty && seen.add(value.toLowerCase()))
        .join(', ');
  }

  final Geocoding _geocoding = Geocoding();

  // ============================================================
  // GET CURRENT LOCATION
  // ============================================================

  Future<ExpenseLocation> getCurrentLocation() async {

    if (kIsWeb) {
      throw Exception(
        'Address lookup on web requires a reverse geocoding API.',
      );
    }

    // CHECK LOCATION SERVICE

    final serviceEnabled =
        await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception(
        'Please turn on GPS location from device settings.',
      );
    }

    // CHECK LOCATION PERMISSION

    LocationPermission permission =
        await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {

      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {

      throw Exception(
        'Location permission is required to submit expense.',
      );
    }

    if (permission == LocationPermission.deniedForever) {

      throw Exception(
        'Location permission is permanently denied. '
        'Please allow location from app settings.',
      );
    }

    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {

      throw Exception(
        'Location permission is not available.',
      );
    }

    // GET LATITUDE AND LONGITUDE

    Position position;

    try {

      position = await Geolocator.getCurrentPosition(

        locationSettings: const LocationSettings(

          accuracy: LocationAccuracy.high,

          timeLimit: Duration(seconds: 25),
        ),
      );

    } on TimeoutException {

      throw Exception(
        'Unable to get GPS location. Please try again.',
      );
    }

    // GET GEOADDRESS

    final geoaddress = await _getGeoAddress(

      position.latitude,

      position.longitude,
    );

    return ExpenseLocation(

      lat: position.latitude,

      long: position.longitude,

      geoaddress: geoaddress,
    );
  }

  // ============================================================
  // REVERSE GEOCODING
  // ============================================================

  Future<String> _getGeoAddress(
    double latitude,
    double longitude,
  ) async {

    try {

      final List<Placemark> placemarks =
          await _geocoding.placemarkFromCoordinates(

        latitude,

        longitude,

      ).timeout(
        const Duration(seconds: 15),
      );

      if (placemarks.isEmpty) {

        throw Exception('Address not available');
      }

      final place = placemarks.first;

      final address = formatAddress(place);

      if (address.isEmpty) {

        throw Exception('Address not available');
      }

      return address;

    } catch (_) {

      throw Exception(
        'Unable to find your current address. '
        'Check your internet connection and try again.',
      );
    }
  }
}
