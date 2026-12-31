import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dealer_ask_later_service.dart';
import 'nearby_dealer_api.dart';
import 'dealer_notification_service.dart';

class NearbyDealerService {
  NearbyDealerService._();

  static final NearbyDealerService instance =
      NearbyDealerService._();

  final NearbyDealerApi _api =
      NearbyDealerApi();

  final SharedPreferencesAsync _prefs =
      SharedPreferencesAsync();

  static const String activeUserKey =
      'nearby_dealer_active_user';

  static const Duration apiInterval =
      Duration(minutes: 1);

  static const Duration alertCooldown =
      Duration(minutes: 30);

  bool _isChecking = false;

  DateTime? _lastApiCall;

  String _pendingKey(String userId) {
    return 'nearby_dealer_pending_$userId';
  }

  String _lastAlertKey(String userId) {
    return 'nearby_dealer_last_alert_$userId';
  }

  String _pendingTimeKey(String userId) {
    return 'nearby_dealer_pending_time_$userId';
  }

  // =============================================
  // START MONITORING
  // =============================================

  Future<void> startMonitoring(
    String userId,
  ) async {
    userId = userId.trim();

    if (userId.isEmpty || userId == '0') {
      return;
    }

    await _prefs.setString(
      activeUserKey,
      userId,
    );

    _lastApiCall = null;

    debugPrint(
      '[DEALER SERVICE] MONITORING STARTED',
    );
  }

  // =============================================
  // GET ACTIVE USER
  // =============================================

  Future<String?> getActiveUser() async {
    return await _prefs.getString(
      activeUserKey,
    );
  }

  // =============================================
  // CHECK NEARBY DEALERS
  //
  // null = API not checked or check failed
  // 0    = no nearby dealers returned
  // > 0  = actual nearby dealer count
  // =============================================

  Future<void> askLater({
    required String userId,
    required double latitude,
    required double longitude,
  }) async {
    await DealerAskLaterService.saveLocation(
      userId: userId, latitude: latitude, longitude: longitude,
    );
    // The previous location's cooldown must not block a new area.
    await _prefs.remove(_lastAlertKey(userId));
    await clearPendingAlert(userId);
    await DealerNotificationService.cancelNotification();
  }

  Future<int?> checkNearbyDealers({
    required double latitude,
    required double longitude,
    required double accuracy,
    bool refreshOnLock = false,
  }) async {
    if (_isChecking) return null;

    if (!accuracy.isFinite ||
        accuracy < 0 ||
        accuracy > 100) {
      debugPrint(
        '[DEALER SERVICE] INVALID GPS ACCURACY',
      );

      return null;
    }

    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180 ||
        (latitude == 0 && longitude == 0)) {
      debugPrint(
        '[DEALER SERVICE] INVALID COORDINATES',
      );

      return null;
    }

    _isChecking = true;

    try {
      final userId = await getActiveUser();

      if (userId == null ||
          userId.isEmpty ||
          userId == '0') {
        return null;
      }

      if (await DealerAskLaterService.isLocationSkipped(
        userId: userId, latitude: latitude, longitude: longitude,
      )) {
        await clearPendingAlert(userId);
        return 0;
      }

      final now = DateTime.now();

      // ========================================
      // PREVENT FREQUENT API REQUESTS
      // ========================================

      if (!refreshOnLock && _lastApiCall != null &&
          now.difference(_lastApiCall!) <
              apiInterval) {
        debugPrint(
          '[DEALER SERVICE] API INTERVAL ACTIVE',
        );

        return null;
      }

      _lastApiCall = now;

      // ========================================
      // CALL EXISTING API
      // ========================================

      final dealers = await _api.getNearbyDealers(
        userId: userId,
        latitude: latitude,
        longitude: longitude,
      );

      // CHECK USER DID NOT LOGOUT

      if (await getActiveUser() != userId) {
        return null;
      }

      final count = dealers.length;

      debugPrint(
        '[DEALER SERVICE] ACTUAL NEARBY DEALERS: $count',
      );

      // ========================================
      // NO NEARBY DEALERS
      // ========================================

      if (count == 0) {
        await clearPendingAlert(userId);

        await DealerNotificationService
            .cancelNotification();

        debugPrint(
          '[DEALER SERVICE] NO NEARBY DEALERS',
        );

        return 0;
      }

      // ========================================
      // EXISTING PENDING ALERT
      // ========================================

      final pendingCount =
          await getPendingCount(userId);

      if (pendingCount > 0) {
        await _prefs.setInt(
          _pendingKey(userId),
          count,
        );

        await _prefs.setInt(
          _pendingTimeKey(userId),
          now.millisecondsSinceEpoch,
        );

        debugPrint(
          '[DEALER SERVICE] PENDING ALERT UPDATED: $count',
        );

        // IMPORTANT: RETURN ACTUAL DEALER COUNT

        return count;
      }

      // ========================================
      // CHECK NOTIFICATION COOLDOWN
      // ========================================

      final lastAlertTime =
          await _prefs.getInt(
            _lastAlertKey(userId),
          ) ??
          0;

      final currentTime =
          now.millisecondsSinceEpoch;

      final elapsed =
          currentTime - lastAlertTime;

      if (elapsed >= 0 &&
          elapsed <
              alertCooldown.inMilliseconds) {
        debugPrint(
          '[DEALER SERVICE] ALERT COOLDOWN ACTIVE',
        );

        debugPrint(
          '[DEALER SERVICE] AVAILABLE DEALERS: $count',
        );

        // IMPORTANT:
        // COOLDOWN DOES NOT MEAN NO DEALERS.

        return count;
      }

      // ========================================
      // SAVE PENDING ALERT
      // ========================================

      await _prefs.setInt(
        _pendingKey(userId),
        count,
      );

      await _prefs.setInt(
        _pendingTimeKey(userId),
        currentTime,
      );

      await _prefs.setInt(
        _lastAlertKey(userId),
        currentTime,
      );

      // ========================================
      // The background service posts one notification while locked.
      debugPrint(
        '[DEALER SERVICE] ALERT CREATED: $count',
      );

      return count;

    } catch (error, stackTrace) {
      debugPrint(
        '[DEALER SERVICE] ERROR: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      return null;

    } finally {
      _isChecking = false;
    }
  }

  // =============================================
  // GET PENDING DEALER COUNT
  // =============================================

  Future<int> getPendingCount(
    String userId,
  ) async {
    return await _prefs.getInt(
          _pendingKey(userId),
        ) ??
        0;
  }

  // =============================================
  // CLEAR PENDING ALERT
  // =============================================

  Future<void> clearPendingAlert(
    String userId,
  ) async {
    await _prefs.remove(
      _pendingKey(userId),
    );

    await _prefs.remove(
      _pendingTimeKey(userId),
    );
  }

  // =============================================
  // STOP MONITORING
  // =============================================

  Future<void> stopMonitoring() async {
    final userId = await getActiveUser();

    await _prefs.remove(
      activeUserKey,
    );

    if (userId != null) {
      await clearPendingAlert(userId);

      await _prefs.remove(
        _lastAlertKey(userId),
      );
    }

    _lastApiCall = null;

    await DealerNotificationService
        .cancelNotification();

    debugPrint(
      '[DEALER SERVICE] MONITORING STOPPED',
    );
  }
}