import 'dealer_ask_later_service.dart';
import 'nearby_dealer_api.dart';
import 'package:solufine/core/theme/data/theme_local_storage.dart';

// ==============================================
// PACKAGE IMPORTS
// ==============================================

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

// EXISTING API CLIENT
import 'package:solufine/core/services/nearby_dealer/dealer_unlock_bridge.dart';

class DealerUnlockHandler {
  DealerUnlockHandler._();

  static bool _isChecking = false;

  static bool _enabled = false;

  // ==============================================
  // START LISTENING
  // ==============================================

  static Future<void> start({
    required Future<String?> Function() readActiveUser,

    Future<void> Function()? onLocked,
  }) async {
    if (!DealerUnlockBridgeForNearByDealer.isSupported) {
      return;
    }

    if (_enabled) return;

    _enabled = true;

    try {
      await DealerUnlockBridgeForNearByDealer.listenForScreenEvents(
        // ========================================
        // MOBILE SCREEN UNLOCKED
        // ========================================

        onUnlocked: () async {
          debugPrint('NEARBY DEALER: MOBILE UNLOCKED');

          await _checkNearbyDealers(readActiveUser: readActiveUser);
        },

        // ========================================
        // MOBILE SCREEN LOCKED
        // ========================================
        onLocked: () async {
          debugPrint('NEARBY DEALER: MOBILE LOCKED');

          // IMMEDIATE API / NOTIFICATION CHECK

          if (_enabled && onLocked != null) {
            await onLocked();
          }
        },
      );

      debugPrint('NEARBY DEALER: UNLOCK LISTENER STARTED');
    } catch (error, stackTrace) {
      _enabled = false;

      debugPrint('NEARBY DEALER LISTENER ERROR: $error');

      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // ==============================================
  // CHECK NEARBY DEALERS AFTER MOBILE UNLOCK
  // ==============================================

  static Future<void> _checkNearbyDealers({
    required Future<String?> Function() readActiveUser,
  }) async {
    if (!_enabled || _isChecking) return;

    _isChecking = true;

    try {
      // Wait until Android lock screen
      // has finished closing.

      await Future.delayed(const Duration(milliseconds: 700));

      // ==========================================
      // READ CURRENT LOGIN USER
      // ==========================================

      final preferences = await SharedPreferences.getInstance();

      await preferences.reload();

      final userId = (await readActiveUser())?.trim();

      if (!_enabled || userId == null || userId.isEmpty || userId == '0') {
        debugPrint('NEARBY DEALER: LOGIN USER NOT AVAILABLE');

        return;
      }

      debugPrint('NEARBY DEALER: ACTIVE USER AVAILABLE');

      // ==========================================
      // CHECK OVERLAY PERMISSION
      // ==========================================

      final hasPermission =
          await DealerUnlockBridgeForNearByDealer.hasPermission();

      if (!hasPermission) {
        debugPrint('NEARBY DEALER: OVERLAY PERMISSION DENIED');

        return;
      }

      // ==========================================
      // Restore the current account after a service restart or sign-in.
      final consent = preferences.getBool(
        DealerUnlockBridgeForNearByDealer.choiceKey(userId),
      );
      if (!_enabled || await readActiveUser() != userId) return;
      if (!await DealerUnlockBridgeForNearByDealer.restoreOverlay(
        userId,
        consent,
      )) {
        debugPrint('NEARBY DEALER: overlay consent missing or disabled');
        return;
      }

      // CHECK NATIVE POPUP CONDITIONS
      // ==========================================

      final canShow = await DealerUnlockBridgeForNearByDealer.canShowOverlay(
        userId,
      );

      if (!canShow) {
        debugPrint('NEARBY DEALER: NATIVE POPUP NOT REQUIRED');

        return;
      }

      // ==========================================
      // CHECK GPS SERVICE
      // ==========================================

      final gpsEnabled = await Geolocator.isLocationServiceEnabled();

      if (!gpsEnabled) {
        debugPrint('NEARBY DEALER: GPS DISABLED');

        return;
      }

      // ==========================================
      // CHECK LOCATION PERMISSION
      // ==========================================

      final permission = await Geolocator.checkPermission();

      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        debugPrint('NEARBY DEALER: LOCATION PERMISSION DENIED');

        return;
      }

      // ==========================================
      // GET CURRENT LOCATION
      // ==========================================

      debugPrint('NEARBY DEALER: GETTING CURRENT LOCATION');

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,

          timeLimit: Duration(seconds: 20),
        ),
      );

      // ==========================================
      // VALIDATE CURRENT LOCATION
      // ==========================================

      if (!_validCoordinates(position.latitude, position.longitude)) {
        debugPrint('NEARBY DEALER: INVALID LOCATION');

        return;
      }

      // ==========================================
      // CHECK GPS ACCURACY
      // ==========================================

      if (!position.accuracy.isFinite ||
          position.accuracy < 0 ||
          position.accuracy > 150) {
        debugPrint(
          'NEARBY DEALER: LOW GPS ACCURACY '
          '${position.accuracy}',
        );

        return;
      }

      // ==========================================
      // Use the same request and radius rules as the foreground dialog.
      final dealers = await NearbyDealerApi().getNearbyDealers(
        userId: userId,
        latitude: position.latitude,
        longitude: position.longitude,
      );
      final dealerCount = dealers.length;
      if (dealerCount == 0) return;
      // RECHECK LOGIN USER
      // ==========================================

      await preferences.reload();

      final currentUser = (await readActiveUser())?.trim();

      if (!_enabled || currentUser != userId) {
        debugPrint('NEARBY DEALER: LOGIN SESSION CHANGED');

        return;
      }

      // ==========================================
      // RECHECK OVERLAY CONDITIONS
      // ==========================================

      final stillCanShow =
          await DealerUnlockBridgeForNearByDealer.canShowOverlay(userId);

      if (!stillCanShow) {
        debugPrint('NEARBY DEALER: POPUP CONDITIONS CHANGED');

        return;
      }

      // ==========================================
      // DISPLAY NATIVE ANDROID POPUP
      // ==========================================

      if (await DealerAskLaterService.isLocationSkipped(
        userId: userId, latitude: position.latitude, longitude: position.longitude,
      )) {
        return;
      }
      if (!_enabled || await readActiveUser() != userId) return;

      String? themeId;
      try {
        themeId = await ThemeLocalStorage(SharedPreferencesAsync()).getSavedThemeId();
      } catch (error) {
        debugPrint('Unable to load dealer overlay theme: $error');
      }
      final displayed =
          await DealerUnlockBridgeForNearByDealer.showDealerOverlay(
            dealerCount: dealerCount,
            themeId: themeId,
            latitude: position.latitude,
            longitude: position.longitude,

            userId: userId,
          );

      debugPrint('NEARBY DEALER POPUP DISPLAYED: $displayed');
    } on DioException catch (error) {
      debugPrint('========================================');

      debugPrint('NEARBY DEALER API ERROR: ${error.message}');

      debugPrint('NEARBY DEALER ERROR TYPE: ${error.type}');

      debugPrint(
        'NEARBY DEALER STATUS CODE: '
        '${error.response?.statusCode}',
      );

      debugPrint('========================================');
    } catch (error, stackTrace) {
      debugPrint('NEARBY DEALER UNLOCK ERROR: $error');

      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _isChecking = false;
    }
  }

  // ==============================================
  // VALIDATE LATITUDE AND LONGITUDE
  // ==============================================

  static bool _validCoordinates(double latitude, double longitude) {
    return latitude.isFinite &&
        longitude.isFinite &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180 &&
        !(latitude == 0 && longitude == 0);
  }

  // ==============================================
  // STOP SCREEN UNLOCK LISTENER
  // ==============================================

  static Future<void> stop() async {
    _enabled = false;

    try {
      await DealerUnlockBridgeForNearByDealer.stopListening();

      debugPrint('NEARBY DEALER UNLOCK LISTENER STOPPED');
    } catch (error) {
      debugPrint('NEARBY DEALER STOP ERROR: $error');
    }
  }
}
