import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:solufine/core/services/nearby_dealer/local_notification_service.dart';

import 'nearby_dealer_service.dart';
import 'dealer_unlock_handler.dart';
import 'dealer_unlock_bridge.dart';

class NearbyDealerBackgroundService {

  static bool get _isAndroid =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  static Timer? _dealerTimer;

  static StreamSubscription? _checkSubscription;

  static StreamSubscription? _stopSubscription;

  static bool _attached = false;

  static bool _isChecking = false;

  static bool _pendingLockCheck = false;

  static int _lastNotifiedCount = 0;

  static String? _lastNotifiedUser;

  static int _generation = 0;

  static const Duration _checkInterval =
      Duration(seconds: 60);

  // ==========================================
  // INITIALIZE
  // ==========================================

  static Future<void> initialize() async {

    if (!_isAndroid) return;

    await LocalNotificationService.instance
        .initialize();

    debugPrint(
      '[DEALER BACKGROUND] INITIALIZED',
    );
  }

  // ==========================================
  // REQUEST PERMISSIONS
  // CALL ONLY FROM FOREGROUND
  // ==========================================

  static Future<bool> requestPermissions() async {

    if (!_isAndroid) return false;

    final gpsEnabled =
        await Geolocator.isLocationServiceEnabled();

    if (!gpsEnabled) {

      debugPrint(
        '[DEALER BACKGROUND] GPS DISABLED',
      );

      return false;
    }

    var permission =
        await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {

      permission =
          await Geolocator.requestPermission();
    }

    if (
      permission != LocationPermission.always &&
      permission != LocationPermission.whileInUse
    ) {

      debugPrint(
        '[DEALER BACKGROUND] LOCATION PERMISSION MISSING',
      );

      return false;
    }

    // Request notification permission from UI.

    try {

      await LocalNotificationService.instance
          .initialize();

      await LocalNotificationService.instance
          .requestPermission();

    } catch (error) {

      debugPrint(
        '[DEALER BACKGROUND] '
        'Notification permission request error: $error',
      );
    }

    final notificationEnabled =
        await DealerUnlockBridgeForNearByDealer
            .areNotificationsEnabled();

    debugPrint(
      '[DEALER BACKGROUND] '
      'Notification enabled: $notificationEnabled',
    );

    debugPrint(
      '[DEALER BACKGROUND] '
      'Location permission: $permission',
    );

    // Notification permission should not prevent
    // separately authorized overlay functionality.

    return true;
  }

  // ==========================================
  // START DEALER MONITORING
  // ==========================================

  static Future<bool> start(
    String userId,
  ) async {

    if (!_isAndroid) return false;

    userId = userId.trim();

    if (userId.isEmpty || userId == '0') {

      return false;
    }

    try {

      final permissionGranted =
          await requestPermissions();

      if (!permissionGranted) {

        return false;
      }

      await NearbyDealerService.instance
          .startMonitoring(userId);

      final service =
          FlutterBackgroundService();

      final running =
          await service.isRunning();

      debugPrint(
        '[DEALER BACKGROUND] '
        'Location service running: $running',
      );

      if (running) {

        service.invoke(
          'dealer_check_now',
        );

      } else {

        debugPrint(
          '[DEALER BACKGROUND] '
          'Waiting for employee location service',
        );
      }

      return true;

    } catch (error, stackTrace) {

      debugPrint(
        '[DEALER BACKGROUND] START ERROR: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      return false;
    }
  }

  // ==========================================
  // READ ACTIVE USER IN BACKGROUND ISOLATE
  // ==========================================

  static Future<String?> _getActiveUser() async {

    if (!_attached) return null;

    final preferences =
        await SharedPreferences.getInstance();

    await preferences.reload();

    final userId =
        await NearbyDealerService.instance
            .getActiveUser();

    if (
      !_attached ||
      userId == null ||
      userId.trim().isEmpty ||
      userId == '0'
    ) {

      return null;
    }

    return userId.trim();
  }

  // ==========================================
  // ATTACH TO EXISTING LOCATION SERVICE
  // ==========================================

  static Future<void> attachToRunningService(
    ServiceInstance service,
  ) async {

    if (!_isAndroid || _attached) {

      return;
    }

    _attached = true;

    _generation++;

    final generation = _generation;

    try {

      debugPrint(
        '========================================',
      );

      debugPrint(
        '[DEALER BACKGROUND] ATTACHED TO LOCATION SERVICE',
      );

      debugPrint(
        '========================================',
      );

      // Register service events.

      await _checkSubscription?.cancel();

      _checkSubscription =
          service.on('dealer_check_now').listen(
        (_) {

          unawaited(_checkNearbyDealers());
        },
      );

      await _stopSubscription?.cancel();

      _stopSubscription =
          service.on('dealer_monitoring_stop').listen(
        (_) async {

          _generation++;

          _pendingLockCheck = false;

          _lastNotifiedCount = 0;

          _lastNotifiedUser = null;

          await DealerUnlockBridgeForNearByDealer
              .cancelDealerNotification();

          debugPrint(
            '[DEALER BACKGROUND] MONITORING DISABLED',
          );
        },
      );

      // Register screen lock and unlock events.

      await DealerUnlockHandler.start(

        readActiveUser: _getActiveUser,

        onLocked: () async {

          debugPrint(
            '========================================',
          );

          debugPrint(
            '[DEALER BACKGROUND] SCREEN LOCKED',
          );

          debugPrint(
            '========================================',
          );

          await _checkNearbyDealers(
            forceNotification: true,
          );
        },
      );

      if (
        !_attached ||
        generation != _generation
      ) {

        if (!_attached) {

          await DealerUnlockHandler.stop();
        }

        return;
      }

      // Start periodic dealer check.

      _dealerTimer?.cancel();

      _dealerTimer = Timer.periodic(
        _checkInterval,
        (_) {

          debugPrint(
            '[DEALER BACKGROUND] PERIODIC CHECK',
          );

          unawaited(
            _checkNearbyDealers(),
          );
        },
      );

      // Initial check.

      unawaited(
        _checkNearbyDealers(),
      );

      debugPrint(
        '[DEALER BACKGROUND] ATTACH SUCCESS',
      );

    } catch (error, stackTrace) {

      await detachFromRunningService();

      debugPrint(
        '[DEALER BACKGROUND] ATTACH ERROR: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );
    }
  }

  // ==========================================
  // VALIDATE GPS LOCATION
  // ==========================================

  static bool _isValidPosition(
    Position position,
  ) {

    if (
      !position.accuracy.isFinite ||
      position.accuracy < 0 ||
      position.accuracy > 100
    ) {

      return false;
    }

    if (
      !position.latitude.isFinite ||
      !position.longitude.isFinite ||
      position.latitude < -90 ||
      position.latitude > 90 ||
      position.longitude < -180 ||
      position.longitude > 180
    ) {

      return false;
    }

    if (
      position.latitude == 0 &&
      position.longitude == 0
    ) {

      return false;
    }

    return true;
  }

  // ==========================================
  // GET CURRENT GPS LOCATION
  // ==========================================

  static Future<Position?> _getPosition() async {

    try {

      final position =
          await Geolocator.getCurrentPosition(

        locationSettings: const LocationSettings(

          accuracy: LocationAccuracy.high,

          timeLimit: Duration(seconds: 20),
        ),
      );

      if (_isValidPosition(position)) {

        debugPrint(
          '[DEALER BACKGROUND] CURRENT GPS RECEIVED',
        );

        return position;
      }

      debugPrint(
        '[DEALER BACKGROUND] INVALID GPS LOCATION',
      );

    } catch (error) {

      debugPrint(
        '[DEALER BACKGROUND] CURRENT GPS ERROR: $error',
      );
    }

    // ========================================
    // FALLBACK TO RECENT CACHED LOCATION
    // ========================================

    try {

      final lastPosition =
          await Geolocator.getLastKnownPosition();

      if (lastPosition == null) {

        return null;
      }

      if (!_isValidPosition(lastPosition)) {

        return null;
      }

      final age = DateTime.now().difference(
        lastPosition.timestamp,
      );

      if (
        age.isNegative ||
        age > const Duration(minutes: 2)
      ) {

        debugPrint(
          '[DEALER BACKGROUND] CACHED GPS TOO OLD',
        );

        return null;
      }

      debugPrint(
        '[DEALER BACKGROUND] USING RECENT CACHED GPS',
      );

      return lastPosition;

    } catch (error) {

      debugPrint(
        '[DEALER BACKGROUND] CACHED GPS ERROR: $error',
      );

      return null;
    }
  }

  // ==========================================
  // VALIDATE CURRENT MONITORING SESSION
  // ==========================================

  static Future<bool> _isSessionValid(
    String userId,
    int generation,
  ) async {

    if (
      !_attached ||
      generation != _generation
    ) {

      return false;
    }

    final currentUser =
        await _getActiveUser();

    return
        _attached &&
        generation == _generation &&
        currentUser == userId;
  }

  // ==========================================
  // CHECK NEARBY DEALERS
  // ==========================================

  static Future<void> _checkNearbyDealers({

    bool forceNotification = false,

  }) async {

    if (!_attached) return;

    // Prevent simultaneous API calls.

    if (_isChecking) {

      if (forceNotification) {

        _pendingLockCheck = true;

        debugPrint(
          '[DEALER BACKGROUND] LOCK CHECK QUEUED',
        );
      }

      return;
    }

    _isChecking = true;

    final generation = _generation;

    try {

      // ======================================
      // STEP 1: GET ACTIVE USER
      // ======================================

      final userId =
          await _getActiveUser();

      if (userId == null) {

        debugPrint(
          '[DEALER BACKGROUND] NO ACTIVE USER',
        );

        return;
      }

      if (_lastNotifiedUser != userId) {

        _lastNotifiedUser = userId;

        _lastNotifiedCount = 0;
      }

      // ======================================
      // STEP 2: CHECK GPS
      // ======================================

      final gpsEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!gpsEnabled) {

        debugPrint(
          '[DEALER BACKGROUND] GPS DISABLED',
        );

        return;
      }

      // ======================================
      // STEP 3: GET LOCATION
      // ======================================

      final position =
          await _getPosition();

      if (
        !_attached ||
        position == null
      ) {

        debugPrint(
          '[DEALER BACKGROUND] LOCATION UNAVAILABLE',
        );

        return;
      }

      if (!await _isSessionValid(userId, generation)) {

        return;
      }

      debugPrint(
        '========================================',
      );

      debugPrint(
        '[DEALER BACKGROUND] Latitude: ${position.latitude}',
      );

      debugPrint(
        '[DEALER BACKGROUND] Longitude: ${position.longitude}',
      );

      debugPrint(
        '[DEALER BACKGROUND] Accuracy: ${position.accuracy}',
      );

      // ======================================
      // STEP 4: CALL EXISTING DEALER API
      // ======================================

      debugPrint(
        '[DEALER BACKGROUND] DEALER API CALLING',
      );

      final dealerCount = await NearbyDealerService.instance.checkNearbyDealers(

        latitude: position.latitude,

        longitude: position.longitude,

        accuracy: position.accuracy,
        refreshOnLock: forceNotification,
      );

      if (!await _isSessionValid(userId, generation)) {

        return;
      }

      // ======================================
      // A dismissed dialog has no pending count, even when dealers are nearby.
      if (dealerCount == null) return;
      if (dealerCount <= 0) {

        _lastNotifiedCount = 0;

        await DealerUnlockBridgeForNearByDealer
            .cancelDealerNotification();

        debugPrint(
          '[DEALER BACKGROUND] NO NEARBY DEALERS',
        );

        return;
      }

      // ======================================
      // STEP 7: PREVENT DUPLICATE NOTIFICATIONS
      // ======================================

      final shouldNotify =
          forceNotification ||
          _lastNotifiedCount != dealerCount;

      if (!shouldNotify) {

        debugPrint(
          '[DEALER BACKGROUND] '
          'SAME DEALER COUNT - SKIPPED',
        );

        return;
      }

      // ======================================
      // STEP 8: CHECK NOTIFICATION PERMISSION
      // ======================================

      final notificationsEnabled =
          await DealerUnlockBridgeForNearByDealer
              .areNotificationsEnabled();

      if (!notificationsEnabled) {

        debugPrint(
          '[DEALER BACKGROUND] '
          'NOTIFICATION PERMISSION DISABLED',
        );

        return;
      }

      if (!await _isSessionValid(userId, generation)) {

        return;
      }

      // ======================================
      // STEP 9: NATIVE ANDROID NOTIFICATION
      // ======================================

      final displayed =
          await DealerUnlockBridgeForNearByDealer
              .showDealerNotification(

        dealerCount: dealerCount,
      );

      if (!await _isSessionValid(userId, generation)) {

        await DealerUnlockBridgeForNearByDealer
            .cancelDealerNotification();

        return;
      }

      if (displayed) {

        _lastNotifiedCount = dealerCount;

        debugPrint(
          '[DEALER BACKGROUND] '
          'NOTIFICATION POSTED SUCCESSFULLY',
        );

      } else {

        debugPrint(
          '[DEALER BACKGROUND] '
          'NOTIFICATION COULD NOT BE POSTED',
        );
      }

      debugPrint(
        '========================================',
      );

    } catch (error, stackTrace) {

      debugPrint(
        '[DEALER BACKGROUND] CHECK ERROR: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

    } finally {

      _isChecking = false;

      // Process a screen-lock event received
      // while another API request was running.

      if (_attached && _pendingLockCheck) {

        _pendingLockCheck = false;

        unawaited(
          _checkNearbyDealers(
            forceNotification: true,
          ),
        );
      }
    }
  }

  // ==========================================
  // MANUAL DEALER CHECK
  // ==========================================

  static Future<void> checkNow() async {

    if (!_isAndroid) return;

    final service =
        FlutterBackgroundService();

    if (await service.isRunning()) {

      service.invoke(
        'dealer_check_now',
      );
    }
  }

  // ==========================================
  // SERVICE STATUS
  // ==========================================

  static Future<bool> isRunning() async {

    if (!_isAndroid) return false;

    return FlutterBackgroundService()
        .isRunning();
  }

  // ==========================================
  // STOP DEALER MONITORING ON LOGOUT
  // ==========================================

  static Future<void> stop() async {

    if (!_isAndroid) return;

    await NearbyDealerService.instance
        .stopMonitoring();

    try {

      final service =
          FlutterBackgroundService();

      if (await service.isRunning()) {

        service.invoke(
          'dealer_monitoring_stop',
        );
      }

      await DealerUnlockBridgeForNearByDealer
          .disableOverlay();

      await DealerUnlockBridgeForNearByDealer
          .clearOpenRequest();

      await DealerUnlockBridgeForNearByDealer
          .cancelDealerNotification();

      debugPrint(
        '[DEALER BACKGROUND] MONITORING STOPPED',
      );

    } catch (error, stackTrace) {

      debugPrint(
        '[DEALER BACKGROUND] STOP ERROR: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );
    }

    // Do not stop employee location tracking.
  }

  // ==========================================
  // DETACH WHEN LOCATION SERVICE STOPS
  // ==========================================

  static Future<void> detachFromRunningService() async {

    _attached = false;

    _generation++;

    _pendingLockCheck = false;

    _lastNotifiedCount = 0;

    _lastNotifiedUser = null;

    _dealerTimer?.cancel();

    _dealerTimer = null;

    await _checkSubscription?.cancel();

    _checkSubscription = null;

    await _stopSubscription?.cancel();

    _stopSubscription = null;

    try {

      await DealerUnlockHandler.stop();

      await DealerUnlockBridgeForNearByDealer
          .cancelDealerNotification();

    } catch (error) {

      debugPrint(
        '[DEALER BACKGROUND] DETACH ERROR: $error',
      );
    }

    debugPrint(
      '[DEALER BACKGROUND] DETACHED',
    );
  }
}