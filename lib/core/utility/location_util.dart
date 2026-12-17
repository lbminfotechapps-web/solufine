// import 'package:geocoding/geocoding.dart';
// import 'package:geolocator/geolocator.dart';
// import 'address_formatter.dart';

// class LocationUtil {
//   LocationUtil._();

//   static final LocationUtil instance = LocationUtil._();

//   final Geocoding _geocoding = Geocoding();

//   Future<Position?> getCurrentLocation() async {
//     try {
//       final serviceEnabled = await Geolocator.isLocationServiceEnabled();

//       if (!serviceEnabled) {
//         return null;
//       }

//       LocationPermission permission = await Geolocator.checkPermission();

//       if (permission == LocationPermission.denied) {
//         permission = await Geolocator.requestPermission();
//       }

//       if (permission == LocationPermission.denied ||
//           permission == LocationPermission.deniedForever) {
//         return null;
//       }

//       return await Geolocator.getCurrentPosition(
//         locationSettings: const LocationSettings(
//           accuracy: LocationAccuracy.high,
//         ),
//       );
//     } catch (e) {
//       return null;
//     }
//   }

//   Future<String> getAddress(double latitude, double longitude) async {
//     try {
//       final placemarks = await _geocoding.placemarkFromCoordinates(
//         latitude,
//         longitude,
//       );

//       if (placemarks.isEmpty) {
//         return '';
//       }

//       final place = placemarks.first;

//       final addressParts = <String>[
//         place.name ?? '',
//         place.street ?? '',
//         place.subLocality ?? '',
//         place.locality ?? '',
//         place.administrativeArea ?? '',
//         place.postalCode ?? '',
//         place.country ?? '',
//       ];

//       return formatAddressParts(addressParts);
//     } catch (e) {
//       return '';
//     }
//   }
// }




import 'package:flutter/foundation.dart'; // NEW
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import 'address_formatter.dart';

class LocationUtil {
  LocationUtil._();

  static final LocationUtil instance = LocationUtil._();

  // =========================================================================
  // UPDATED: LAZY GEOCODING INITIALIZATION
  // =========================================================================

  // Do not initialize Geocoding when LocationUtil is created.
  // Initialize only when needed on supported platforms.

  late final Geocoding _geocoding = Geocoding();

  // =========================================================================
  // NEW: PLATFORM DETECTION
  // =========================================================================

  bool get isMobilePlatform {
    return !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
  }

  bool get isDesktopPlatform {
    return !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.macOS ||
            defaultTargetPlatform == TargetPlatform.linux);
  }

  // Native reverse geocoding is retained on Android and iOS.
  // Desktop and Web require a separate address API.

  bool get supportsNativeGeocoding {
    return isMobilePlatform;
  }

  // =========================================================================
  // GET CURRENT LOCATION
  // =========================================================================

  
  
  
Future<Position?> getCurrentLocation() async {
  try {
    debugPrint('======================================');
    debugPrint('GET CURRENT LOCATION');
    debugPrint('IS WEB: $kIsWeb');
    debugPrint('PLATFORM: $defaultTargetPlatform');
    debugPrint('======================================');

    // =====================================================================
    // UPDATED: WEB LOCATION
    // =====================================================================

    if (kIsWeb) {
      debugPrint('GETTING BROWSER LOCATION');

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(

          // UPDATED: Use medium accuracy for browser location.
          accuracy: LocationAccuracy.medium,

          timeLimit: Duration(seconds: 30),
        ),
      );

      debugPrint('WEB LOCATION RECEIVED SUCCESSFULLY');
      debugPrint('LOCATION ACCURACY: ${position.accuracy}');

      return position;
    }

    // =====================================================================
    // EXISTING MOBILE AND NATIVE DESKTOP LOCATION
    // =====================================================================

    final serviceEnabled =
        await Geolocator.isLocationServiceEnabled();

    debugPrint('LOCATION SERVICE: $serviceEnabled');

    if (!serviceEnabled) {
      debugPrint('LOCATION SERVICE DISABLED');

      return null;
    }

    LocationPermission permission =
        await Geolocator.checkPermission();

    debugPrint('LOCATION PERMISSION: $permission');

    if (permission == LocationPermission.denied) {

      permission =
          await Geolocator.requestPermission();

      debugPrint('UPDATED PERMISSION: $permission');
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {

      debugPrint('LOCATION PERMISSION DENIED');

      return null;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );

    debugPrint('NATIVE LOCATION RECEIVED');

    return position;

  } catch (e, stackTrace) {

    debugPrint('======================================');
    debugPrint('GET CURRENT LOCATION ERROR');
    debugPrint('IS WEB: $kIsWeb');
    debugPrint('ERROR TYPE: ${e.runtimeType}');
    debugPrint('ACTUAL LOCATION ERROR: $e');
    debugPrint('STACK TRACE: $stackTrace');
    debugPrint('======================================');

    // NEW: Preserve the actual browser exception.
    if (kIsWeb) {
      rethrow;
    }

    // Preserve existing mobile behavior.
    return null;
  }
}




  // =========================================================================
  // GET ADDRESS FROM LATITUDE AND LONGITUDE
  // =========================================================================

  Future<String> getAddress(
    double latitude,
    double longitude,
  ) async {
    try {

      // =====================================================================
      // NEW START: PLATFORM CHECK
      // =====================================================================

      // Do not access native Geocoding on Web or unsupported desktop
      // platforms.

      if (!supportsNativeGeocoding) {

        debugPrint(
          'Native reverse geocoding unavailable '
          'on this platform.',
        );

        // Coordinates remain available.
        // Address requires a separate Web-compatible API.

        return '';
      }

      // =====================================================================
      // NEW END: PLATFORM CHECK
      // =====================================================================


      // =====================================================================
      // EXISTING ANDROID / IOS ADDRESS FETCHING
      // =====================================================================

      final placemarks =
          await _geocoding.placemarkFromCoordinates(
        latitude,
        longitude,
      );

      if (placemarks.isEmpty) {
        return '';
      }

      final place = placemarks.first;

      final addressParts = <String>[
        place.name ?? '',
        place.street ?? '',
        place.subLocality ?? '',
        place.locality ?? '',
        place.administrativeArea ?? '',
        place.postalCode ?? '',
        place.country ?? '',
      ];

      final address = formatAddressParts(addressParts);

      debugPrint('NATIVE ADDRESS RECEIVED');

      return address;

    } catch (e, stackTrace) {

      // UPDATED: Detailed address exception logging.

      debugPrint('======================================');
      debugPrint('GET ADDRESS ERROR');
      debugPrint('IS WEB: $kIsWeb');
      debugPrint('PLATFORM: $defaultTargetPlatform');
      debugPrint('ERROR: $e');
      debugPrint('STACK TRACE: $stackTrace');
      debugPrint('======================================');

      return '';
    }
  }
}

