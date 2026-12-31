

// import 'dart:async';
// import 'dart:math' as math;
// import 'dart:ui';

// // NEW: Cross-platform detection.
// import 'package:flutter/foundation.dart';

// import 'package:flutter/material.dart';
// import 'package:flutter_background_service/flutter_background_service.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// import 'package:solufine/core/location_tracking/app_database.dart';
// import 'package:solufine/core/notifications/local_notification_service.dart';
// import 'package:solufine/core/utility/location_util.dart';

// @pragma('vm:entry-point')
// class BackgroundLocationService {

//   // =========================================================================
//   // NEW: COMMON PLATFORM VALIDATION
//   // =========================================================================

//   static bool get isSupported {
//     return !kIsWeb &&
//         (
//           defaultTargetPlatform == TargetPlatform.android ||
//           defaultTargetPlatform == TargetPlatform.iOS
//         );
//   }

//   // =========================================================================
//   // INITIALIZE BACKGROUND SERVICE
//   // =========================================================================

//   // static Future<void> initialize() async {

//   //   // NEW: Skip Web and native desktop platforms.

//   //   if (!isSupported) {
//   //     debugPrint(
//   //       'BACKGROUND SERVICE INITIALIZE SKIPPED: '
//   //       'Unsupported platform',
//   //     );

//   //     return;
//   //   }

//   //   // EXISTING MOBILE CODE

//   //   final service = FlutterBackgroundService();

//   //   const AndroidNotificationChannel channel =
//   //       AndroidNotificationChannel(
//   //     'location_tracking',
//   //     'Location Tracking',
//   //     description: 'Background location tracking',
//   //     importance: Importance.low,
//   //   );

//   //   final FlutterLocalNotificationsPlugin notifications =
//   //       FlutterLocalNotificationsPlugin();

//   //   await notifications
//   //       .resolvePlatformSpecificImplementation<
//   //         AndroidFlutterLocalNotificationsPlugin
//   //       >()
//   //       ?.createNotificationChannel(channel);

//   //   await service.configure(

//   //     androidConfiguration: AndroidConfiguration(

//   //       onStart: onStart,

//   //       autoStart: false,

//   //       isForegroundMode: true,

//   //       notificationChannelId: 'location_tracking',

//   //       initialNotificationTitle: 'Location Tracking',

//   //       initialNotificationContent:
//   //           'Location tracking is active',

//   //       foregroundServiceNotificationId: 888,
//   //     ),

//   //     iosConfiguration: IosConfiguration(

//   //       autoStart: false,

//   //       onForeground: onStart,

//   //       onBackground: onIosBackground,
//   //     ),
//   //   );

//   //   debugPrint(
//   //     'BACKGROUND LOCATION SERVICE INITIALIZED',
//   //   );
//   // }



// static Future<void> initialize() async {
//   if (!isSupported) {
//     debugPrint(
//       'BACKGROUND SERVICE INITIALIZE SKIPPED: '
//       'Unsupported platform',
//     );

//     return;
//   }

//   final service = FlutterBackgroundService();

//   const AndroidNotificationChannel channel =
//       AndroidNotificationChannel(
//     'location_tracking',
//     'Location Tracking',

//     description: 'Background location tracking',

//     importance: Importance.low,
//   );

//   final FlutterLocalNotificationsPlugin notifications =
//       FlutterLocalNotificationsPlugin();

//   await notifications
//       .resolvePlatformSpecificImplementation<
//           AndroidFlutterLocalNotificationsPlugin>()
//       ?.createNotificationChannel(channel);

//   // INITIALIZE LOCAL AND DEALER NOTIFICATIONS

//   await LocalNotificationService.instance.initialize();

//   await service.configure(
//     androidConfiguration: AndroidConfiguration(
//       onStart: onStart,

//       autoStart: false,

//       isForegroundMode: true,

//       notificationChannelId: 'location_tracking',

//       initialNotificationTitle: 'Location Tracking',

//       initialNotificationContent:
//           'Location tracking is active',

//       foregroundServiceNotificationId: 888,

//       // NEW: IMPORTANT FOR ANDROID 14+

//       foregroundServiceTypes: [
//         AndroidForegroundType.location,
//       ],
//     ),

//     iosConfiguration: IosConfiguration(
//       autoStart: false,

//       onForeground: onStart,

//       onBackground: onIosBackground,
//     ),
//   );

//   debugPrint(
//     'BACKGROUND LOCATION SERVICE INITIALIZED',
//   );
// }



//   // =========================================================================
//   // CHECK SERVICE RUNNING
//   // =========================================================================

//   static Future<bool> isRunning() async {

//     // NEW: MAIN FIX FOR PUNCH STATUS API ERROR.

//     if (!isSupported) {

//       debugPrint(
//         'BACKGROUND SERVICE isRunning() SKIPPED: '
//         'Unsupported platform',
//       );

//       return false;
//     }

//     // EXISTING MOBILE CODE

//     final service = FlutterBackgroundService();

//     final bool running = await service.isRunning();

//     return running;
//   }

//   // =========================================================================
//   // CHECK SERVICE STATUS
//   // =========================================================================

//   static Future<void> checkServiceStatus() async {

//     // NEW

//     if (!isSupported) {

//       debugPrint(
//         'BACKGROUND SERVICE STATUS CHECK SKIPPED',
//       );

//       return;
//     }

//     final service = FlutterBackgroundService();

//     final bool running = await service.isRunning();

//     debugPrint(
//       'BACKGROUND SERVICE RUNNING: $running',
//     );
//   }

//   // =========================================================================
//   // START BACKGROUND SERVICE
//   // =========================================================================

//   static Future<void> start({
//     required int userId,
//   }) async {

//     // NEW: Prevent unsupported native plugin access.

//     if (!isSupported) {

//       debugPrint(
//         'BACKGROUND SERVICE START SKIPPED: '
//         'Unsupported platform',
//       );

//       return;
//     }

//     // EXISTING MOBILE CODE

//     final service = FlutterBackgroundService();

//     final bool running = await service.isRunning();

//     if (!running) {

//       await service.startService();

//     }

//     service.invoke(
//       'setUserId',
//       {'userId': userId},
//     );

//     debugPrint(
//       'BACKGROUND LOCATION SERVICE: '
//       'User ID sent = $userId',
//     );
//   }

//   // =========================================================================
//   // STOP BACKGROUND SERVICE
//   // =========================================================================

//   static Future<void> stop() async {

//     // NEW

//     if (!isSupported) {

//       debugPrint(
//         'BACKGROUND SERVICE STOP SKIPPED: '
//         'Unsupported platform',
//       );

//       return;
//     }

//     // EXISTING MOBILE CODE

//     final service = FlutterBackgroundService();

//     service.invoke('stopService');

//     debugPrint(
//       'BACKGROUND LOCATION SERVICE STOP REQUESTED',
//     );
//   }

//   // =========================================================================
//   // BACKGROUND SERVICE ENTRY POINT
//   // =========================================================================

//   @pragma('vm:entry-point')
//   static void onStart(ServiceInstance service) {

//     // NEW: Additional safety check.

//     if (!isSupported) {
//       return;
//     }

//     DartPluginRegistrant.ensureInitialized();

//     int? userId;

//     // EXISTING: Open Drift database in background isolate.

//     final database = AppDatabase();

//     service.on('setUserId').listen((event) {

//       if (event == null) return;

//       userId = int.tryParse(
//         event['userId']?.toString() ?? '',
//       );

//       debugPrint(
//         'BACKGROUND LOCATION: User ID received = $userId',
//       );
//     });

//     if (service is AndroidServiceInstance) {

//       service.setAsForegroundService();

//       service.setForegroundNotificationInfo(

//         title: 'Location Tracking',

//         content: 'Location tracking is active',
//       );
//     }

//     // NEW: Manage timer and prevent overlapping location requests.

//     Timer? locationTimer;

//     bool isFetchingLocation = false;

//     bool isStopping = false;

//     Future<void>? activeLocationRequest;

//     // =========================================================================
//     // STOP SERVICE LISTENER
//     // =========================================================================

//     service.on('stopService').listen((event) async {

//       if (isStopping) return;

//       isStopping = true;

//       // NEW: Cancel the periodic location timer.

//       locationTimer?.cancel();

//       try {

//         // Wait for any current database operation to finish.

//         await activeLocationRequest;

//         await database.close();

//       } catch (e) {

//         debugPrint(
//           'BACKGROUND DATABASE CLOSE ERROR: $e',
//         );

//       } finally {

//         service.stopSelf();

//         debugPrint(
//           'BACKGROUND LOCATION SERVICE STOPPED',
//         );
//       }
//     });

//     // =========================================================================
//     // GET AND SAVE LOCATION
//     // =========================================================================

//     Future<void> fetchAndSaveLocation() async {

//       try {

//         if (isStopping) return;

//         final int? currentUserId = userId;

//         if (currentUserId == null) {

//           debugPrint(
//             'BACKGROUND LOCATION: User ID is null',
//           );

//           return;
//         }

//         debugPrint('========================================');
//         debugPrint('BACKGROUND LOCATION');
//         debugPrint('CURRENT USER ID: $currentUserId');

//         // UPDATED: Correct debug message.

//         debugPrint('5 MINUTE INTERVAL TRIGGERED');

//         debugPrint('Getting current location...');
//         debugPrint('========================================');

//         // ===================================================================
//         // STEP 1: GET CURRENT LOCATION
//         // ===================================================================

//         final position = await LocationUtil.instance
//             .getCurrentLocation();

//         if (isStopping) return;

//         if (position == null) {

//           debugPrint(
//             'BACKGROUND LOCATION: Location not available',
//           );

//           return;
//         }

//         final latitude =
//             position.latitude.toString();

//         final longitude =
//             position.longitude.toString();

//         debugPrint(
//           'BACKGROUND LOCATION: Latitude = $latitude',
//         );

//         debugPrint(
//           'BACKGROUND LOCATION: Longitude = $longitude',
//         );

//         debugPrint(
//           'BACKGROUND LOCATION: Accuracy = ${position.accuracy}',
//         );

//         // ===================================================================
//         // STEP 2: GET ADDRESS
//         // ===================================================================

//         final address = await LocationUtil.instance
//             .getAddress(
//               position.latitude,
//               position.longitude,
//             );

//         if (isStopping) return;

//         debugPrint(
//           'BACKGROUND LOCATION: Address = $address',
//         );

//         // ===================================================================
//         // STEP 3: READ PREVIOUS LOCATION
//         // ===================================================================

//         final previousLocation =
//             await database.getLastLocation(
//               currentUserId,
//             );

//         if (isStopping) return;

//         double distance = 0.0;

//         if (previousLocation == null) {

//           debugPrint(
//             'BACKGROUND LOCATION: No previous location found',
//           );

//         } else {

//           final previousLatitude = double.tryParse(
//             previousLocation.latitude,
//           );

//           final previousLongitude = double.tryParse(
//             previousLocation.longitude,
//           );

//           final currentLatitude =
//               double.tryParse(latitude);

//           final currentLongitude =
//               double.tryParse(longitude);

//           if (previousLatitude != null &&
//               previousLongitude != null &&
//               currentLatitude != null &&
//               currentLongitude != null) {

//             distance = _calculateDistanceInMeters(

//               previousLatitude,

//               previousLongitude,

//               currentLatitude,

//               currentLongitude,
//             );
//           }

//           debugPrint('========================================');
//           debugPrint('DISTANCE CALCULATION');

//           debugPrint(
//             'Previous Latitude: $previousLatitude',
//           );

//           debugPrint(
//             'Previous Longitude: $previousLongitude',
//           );

//           debugPrint(
//             'Current Latitude: $currentLatitude',
//           );

//           debugPrint(
//             'Current Longitude: $currentLongitude',
//           );

//           debugPrint(
//             'Distance: ${distance.toStringAsFixed(2)} meters',
//           );

//           debugPrint('========================================');
//         }

//         // ===================================================================
//         // STEP 4: SAVE LOCATION IN SQLITE
//         // ===================================================================

//         if (isStopping || userId != currentUserId) {
//           return;
//         }

//         await database.insertLocation(

//           userId: currentUserId,

//           latitude: latitude,

//           longitude: longitude,

//           geoAddress: address,

//           capturedAt:
//               DateTime.now().millisecondsSinceEpoch,

//           accuracy: position.accuracy,

//           provider: 'gps',

//           distance: distance,
//         );

//         debugPrint('========================================');
//         debugPrint('BACKGROUND LOCATION SAVED');

//         debugPrint('User ID: $currentUserId');

//         debugPrint('Latitude: $latitude');

//         debugPrint('Longitude: $longitude');

//         debugPrint('Accuracy: ${position.accuracy}');

//         debugPrint(
//           'Distance: ${distance.toStringAsFixed(2)} meters',
//         );

//         debugPrint('========================================');

//       } catch (error, stackTrace) {

//         debugPrint(
//           'BACKGROUND LOCATION ERROR: $error',
//         );

//         debugPrint(
//           'STACK TRACE: $stackTrace',
//         );
//       }
//     }

//     // =========================================================================
//     // EXISTING: FIVE MINUTE LOCATION TRACKING
//     // =========================================================================

//     locationTimer = Timer.periodic(

//       const Duration(minutes: 5),

//       (timer) async {

//         // NEW: Prevent overlapping requests.

//         if (isFetchingLocation || isStopping) {

//           debugPrint(
//             'BACKGROUND LOCATION: Request skipped',
//           );

//           return;
//         }

//         isFetchingLocation = true;

//         try {

//           activeLocationRequest = fetchAndSaveLocation();

//           await activeLocationRequest;

//         } finally {

//           activeLocationRequest = null;

//           isFetchingLocation = false;
//         }
//       },
//     );
//   }

//   // =========================================================================
//   // IOS BACKGROUND
//   // =========================================================================

//   @pragma('vm:entry-point')
//   static Future<bool> onIosBackground(
//     ServiceInstance service,
//   ) async {
//     return true;
//   }

//   // =========================================================================
//   // DISTANCE CALCULATION
//   // =========================================================================

//   static double _calculateDistanceInMeters(

//     double latitude1,

//     double longitude1,

//     double latitude2,

//     double longitude2,

//   ) {

//     const earthRadius = 6371000.0;

//     final lat1 = latitude1 * math.pi / 180;

//     final lat2 = latitude2 * math.pi / 180;

//     final deltaLat =
//         (latitude2 - latitude1) * math.pi / 180;

//     final deltaLongitude =
//         (longitude2 - longitude1) * math.pi / 180;

//     final a =
//         math.sin(deltaLat / 2) *
//             math.sin(deltaLat / 2) +

//         math.cos(lat1) *
//             math.cos(lat2) *
//             math.sin(deltaLongitude / 2) *
//             math.sin(deltaLongitude / 2);

//     // NEW: Avoid floating point rounding errors.

//     final safeA = a.clamp(0.0, 1.0).toDouble();

//     final c = 2 *
//         math.atan2(
//           math.sqrt(safeA),
//           math.sqrt(1 - safeA),
//         );

//     return earthRadius * c;
//   }
// }


import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:solufine/core/location_tracking/app_database.dart';
import 'package:solufine/core/notifications/local_notification_service.dart';

import 'package:solufine/core/services/nearby_dealer/nearby_dealer_background_service.dart';
import 'package:solufine/core/services/nearby_dealer/nearby_dealer_service.dart';

import 'package:solufine/core/utility/location_util.dart';

@pragma('vm:entry-point')
class BackgroundLocationService {

  // ==============================================
  // CONFIGURATION
  // ==============================================

  static const int notificationId = 888;

  static const String notificationChannelId =
      'location_tracking';

  static const String _trackingUserKey =
      'solufine_employee_tracking_user_id_v1';

  static const String _monitoringChangedEvent =
      'monitoring_changed';

  static const Duration _trackingInterval =
      Duration(minutes: 5);

  static Future<void>? _initialization;

  // ==============================================
  // PLATFORM VALIDATION
  // ==============================================

  static bool get isAndroid =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  static bool get isSupported =>
      !kIsWeb &&
      (
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS
      );

  // ==============================================
  // INITIALIZE SERVICE
  // ==============================================

  static Future<void> initialize() async {

    if (!isSupported) return;

    if (_initialization != null) {

      await _initialization;

      return;
    }

    final initialization = _configureService();

    _initialization = initialization;

    try {

      await initialization;

    } catch (error) {

      _initialization = null;

      rethrow;
    }
  }

  // ==============================================
  // CONFIGURE SHARED BACKGROUND SERVICE
  // ==============================================

  static Future<void> _configureService() async {

    final service =
        FlutterBackgroundService();

    if (isAndroid) {

      const channel = AndroidNotificationChannel(

        notificationChannelId,

        'Solufine Background Service',

        description:
            'Nearby dealer alerts and employee location tracking',

        importance: Importance.low,
      );

      final notifications =
          FlutterLocalNotificationsPlugin();

      await notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }

    try {

      await LocalNotificationService.instance
          .initialize();

    } catch (error) {

      debugPrint(
        '[BACKGROUND] Notification initialization error: $error',
      );
    }

    final configured = await service.configure(

      androidConfiguration: AndroidConfiguration(

        onStart: onStart,

        autoStart: false,

        autoStartOnBoot: false,

        isForegroundMode: true,

        notificationChannelId: notificationChannelId,

        initialNotificationTitle:
            'Solufine Background Service',

        initialNotificationContent:
            'Starting background monitoring',

        foregroundServiceNotificationId:
            notificationId,

        foregroundServiceTypes: [
          AndroidForegroundType.location,
        ],
      ),

      iosConfiguration: IosConfiguration(

        autoStart: false,

        onForeground: onStart,

        onBackground: onIosBackground,
      ),
    );

    if (!configured) {

      throw StateError(
        'Background service configuration failed',
      );
    }

    debugPrint(
      '[BACKGROUND] SHARED SERVICE CONFIGURED',
    );
  }

  // ==============================================
  // GET EMPLOYEE TRACKING USER
  // ==============================================

  static Future<int?> _readTrackingUser() async {

    final preferences =
        await SharedPreferences.getInstance();

    await preferences.reload();

    final userId =
        preferences.getInt(_trackingUserKey);

    if (userId == null || userId <= 0) {

      return null;
    }

    return userId;
  }

  // ==============================================
  // GET ACTIVE DEALER MONITORING USER
  // ==============================================

  static Future<String?> _readDealerUser() async {

    if (!isAndroid) return null;

    final preferences =
        await SharedPreferences.getInstance();

    await preferences.reload();

    final userId =
        await NearbyDealerService.instance
            .getActiveUser();

    if (
      userId == null ||
      userId.trim().isEmpty ||
      userId == '0'
    ) {

      return null;
    }

    return userId.trim();
  }

  // ==============================================
  // CHECK ACTUAL FOREGROUND SERVICE STATUS
  // ==============================================

  static Future<bool> isServiceRunning() async {

    if (!isSupported) return false;

    return FlutterBackgroundService()
        .isRunning();
  }

  // ==============================================
  // CHECK EMPLOYEE TRACKING STATUS
  //
  // IMPORTANT:
  // Service can be running for dealer alerts
  // even when employee is punched out.
  // ==============================================

  static Future<bool> isRunning() async {

    if (!isSupported) return false;

    final userId =
        await _readTrackingUser();

    if (userId == null) {

      return false;
    }

    return await isServiceRunning();
  }

  // ==============================================
  // ENSURE SHARED FOREGROUND SERVICE IS RUNNING
  //
  // Call from foreground application.
  // ==============================================

  static Future<void> _ensureServiceRunning() async {

    if (!isSupported) return;

    await initialize();

    final service =
        FlutterBackgroundService();

    final running =
        await service.isRunning();

    if (!running) {

      debugPrint(
        '[BACKGROUND] STARTING SHARED FOREGROUND SERVICE',
      );

      final started =
          await service.startService();

      if (!started && !await service.isRunning()) {

        throw StateError(
          'Foreground service could not be started',
        );
      }

    } else {

      debugPrint(
        '[BACKGROUND] SHARED SERVICE ALREADY RUNNING',
      );
    }

    service.invoke(
      _monitoringChangedEvent,
    );
  }

  // ==============================================
  // NEW: START SERVICE FOR NEARBY DEALERS
  //
  // This DOES NOT enable employee location history.
  // ==============================================

  static Future<bool> startForDealer({

    required String userId,

  }) async {

    if (!isAndroid) return false;

    userId = userId.trim();

    if (userId.isEmpty || userId == '0') {

      return false;
    }

    try {

      final activeDealerUser =
          await _readDealerUser();

      if (activeDealerUser != userId) {

        debugPrint(
          '[BACKGROUND] DEALER USER NOT ENABLED',
        );

        return false;
      }

      await _ensureServiceRunning();

      debugPrint(
        '[BACKGROUND] DEALER MONITORING SERVICE START REQUESTED',
      );

      return true;

    } catch (error, stackTrace) {

      debugPrint(
        '[BACKGROUND] DEALER SERVICE START ERROR: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      return false;
    }
  }

  // ==============================================
  // START EMPLOYEE LOCATION TRACKING
  //
  // CALL ONLY ON SUCCESSFUL PUNCH-IN
  // ==============================================

  static Future<void> start({

    required int userId,

  }) async {

    if (!isSupported || userId <= 0) return;

    final preferences =
        await SharedPreferences.getInstance();

    final saved = await preferences.setInt(
      _trackingUserKey,
      userId,
    );

    if (!saved) {

      throw StateError(
        'Could not save employee tracking state',
      );
    }

    try {

      await _ensureServiceRunning();

      debugPrint(
        '[BACKGROUND] EMPLOYEE TRACKING ENABLED',
      );

      debugPrint(
        '[BACKGROUND] EMPLOYEE USER ID: $userId',
      );

    } catch (error) {

      await preferences.reload();

      if (preferences.getInt(_trackingUserKey) == userId) {

        await preferences.remove(
          _trackingUserKey,
        );
      }

      debugPrint(
        '[BACKGROUND] TRACKING START ERROR: $error',
      );

      rethrow;
    }
  }

  // ==============================================
  // STOP ONLY EMPLOYEE TRACKING
  //
  // CALL ON SUCCESSFUL PUNCH-OUT
  // DEALER ALERTS CONTINUE AFTER PUNCH-OUT.
  // ==============================================

  static Future<void> stop() async {

    if (!isSupported) return;

    final preferences =
        await SharedPreferences.getInstance();

    await preferences.remove(
      _trackingUserKey,
    );

    final service =
        FlutterBackgroundService();

    if (await service.isRunning()) {

      service.invoke(
        _monitoringChangedEvent,
      );
    }

    debugPrint(
      '[BACKGROUND] EMPLOYEE TRACKING DISABLED',
    );

    debugPrint(
      '[BACKGROUND] DEALER MONITORING NOT DISABLED',
    );
  }

  // ==============================================
  // STOP EVERYTHING ON LOGOUT
  // ==============================================

  static Future<void> stopAllOnLogout() async {

    if (!isSupported) return;

    final preferences =
        await SharedPreferences.getInstance();

    // Remove employee tracking first.

    await preferences.remove(
      _trackingUserKey,
    );

    // Remove dealer monitoring and native overlay.

    if (isAndroid) {

      await NearbyDealerBackgroundService.stop();
    }

    final service =
        FlutterBackgroundService();

    if (await service.isRunning()) {

      service.invoke(
        _monitoringChangedEvent,
      );
    }

    debugPrint(
      '[BACKGROUND] ALL MONITORING STOP REQUESTED',
    );
  }

  // ==============================================
  // CHECK SERVICE STATUS
  // ==============================================

  static Future<void> checkServiceStatus() async {

    if (!isSupported) return;

    final serviceRunning =
        await isServiceRunning();

    final trackingUser =
        await _readTrackingUser();

    final dealerUser =
        await _readDealerUser();

    debugPrint(
      '========================================',
    );

    debugPrint(
      '[BACKGROUND] SERVICE RUNNING: $serviceRunning',
    );

    debugPrint(
      '[BACKGROUND] TRACKING ENABLED: ${trackingUser != null}',
    );

    debugPrint(
      '[BACKGROUND] DEALER ENABLED: ${dealerUser != null}',
    );

    debugPrint(
      '========================================',
    );
  }

  // ==============================================
  // BACKGROUND SERVICE ENTRY POINT
  // ==============================================

  @pragma('vm:entry-point')
  static Future<void> onStart(
    ServiceInstance service,
  ) async {

    DartPluginRegistrant.ensureInitialized();

    debugPrint(
      '========================================',
    );

    debugPrint(
      '[BACKGROUND] SHARED FOREGROUND SERVICE STARTED',
    );

    debugPrint(
      '========================================',
    );

    AppDatabase? database;

    Timer? locationTimer;

    Future<void>? activeLocationRequest;

    int? trackingUserId;

    bool dealerAttached = false;

    bool isStopping = false;

    Future<void> stateTransition =
        Future<void>.value();

    String? lastNotificationMode;

    // ============================================
    // VALIDATE CURRENT TRACKING SESSION
    // ============================================

    Future<bool> isTrackingSessionValid(
      int userId,
    ) async {

      if (isStopping) return false;

      final savedUserId =
          await _readTrackingUser();

      return
          !isStopping &&
          savedUserId == userId &&
          trackingUserId == userId;
    }

    // ============================================
    // SAVE EMPLOYEE LOCATION
    // ============================================

    Future<void> fetchAndSaveLocation() async {

      try {

        if (isStopping) return;

        final currentUserId =
            trackingUserId;

        if (currentUserId == null) {

          debugPrint(
            '[BACKGROUND LOCATION] TRACKING DISABLED',
          );

          return;
        }

        if (!await isTrackingSessionValid(currentUserId)) {

          return;
        }

        debugPrint(
          '========================================',
        );

        debugPrint(
          '[BACKGROUND LOCATION] FETCH STARTED',
        );

        debugPrint(
          '[BACKGROUND LOCATION] USER: $currentUserId',
        );

        // ========================================
        // STEP 1: GET CURRENT LOCATION
        // ========================================

        final position =
            await LocationUtil.instance
                .getCurrentLocation();

        if (
          isStopping ||
          position == null
        ) {

          debugPrint(
            '[BACKGROUND LOCATION] LOCATION NOT AVAILABLE',
          );

          return;
        }

        if (!await isTrackingSessionValid(currentUserId)) {

          return;
        }

        final latitude =
            position.latitude;

        final longitude =
            position.longitude;

        // ========================================
        // STEP 2: VALIDATE COORDINATES
        // ========================================

        if (
          !latitude.isFinite ||
          !longitude.isFinite ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180 ||
          (latitude == 0 && longitude == 0)
        ) {

          debugPrint(
            '[BACKGROUND LOCATION] INVALID COORDINATES',
          );

          return;
        }

        // ========================================
        // STEP 3: GET LOCATION ADDRESS
        // ========================================

        final address =
            await LocationUtil.instance
                .getAddress(
          latitude,
          longitude,
        );

        if (!await isTrackingSessionValid(currentUserId)) {

          return;
        }

        // ========================================
        // STEP 4: OPEN DATABASE ONLY IF TRACKING
        // ========================================

        final db =
            database ??= AppDatabase();

        // ========================================
        // STEP 5: GET PREVIOUS LOCATION
        // ========================================

        final previousLocation =
            await db.getLastLocation(
          currentUserId,
        );

        double distance = 0.0;

        if (previousLocation != null) {

          final previousLatitude =
              double.tryParse(
            previousLocation.latitude,
          );

          final previousLongitude =
              double.tryParse(
            previousLocation.longitude,
          );

          if (
            previousLatitude != null &&
            previousLongitude != null &&
            previousLatitude.isFinite &&
            previousLongitude.isFinite
          ) {

            distance =
                _calculateDistanceInMeters(

              previousLatitude,

              previousLongitude,

              latitude,

              longitude,
            );
          }
        }

        // Recheck punch-in state before DB insert.

        if (!await isTrackingSessionValid(currentUserId)) {

          return;
        }

        // ========================================
        // STEP 6: SAVE EMPLOYEE LOCATION
        // ========================================

        await db.insertLocation(

          userId: currentUserId,

          latitude: latitude.toString(),

          longitude: longitude.toString(),

          geoAddress: address,

          capturedAt:
              DateTime.now().millisecondsSinceEpoch,

          accuracy: position.accuracy,

          provider: 'gps',

          distance: distance,
        );

        debugPrint(
          '========================================',
        );

        debugPrint(
          '[BACKGROUND LOCATION] LOCATION SAVED',
        );

        debugPrint(
          '[BACKGROUND LOCATION] Latitude: $latitude',
        );

        debugPrint(
          '[BACKGROUND LOCATION] Longitude: $longitude',
        );

        debugPrint(
          '[BACKGROUND LOCATION] Distance: $distance meters',
        );

        debugPrint(
          '========================================',
        );

      } catch (error, stackTrace) {

        debugPrint(
          '[BACKGROUND LOCATION] SAVE ERROR: $error',
        );

        debugPrintStack(
          stackTrace: stackTrace,
        );
      }
    }

    // ============================================
    // PREVENT SIMULTANEOUS LOCATION REQUESTS
    // ============================================

    Future<void> runLocationCheck() async {

      if (
        isStopping ||
        trackingUserId == null ||
        activeLocationRequest != null
      ) {

        return;
      }

      final request =
          fetchAndSaveLocation();

      activeLocationRequest = request;

      try {

        await request;

      } finally {

        if (identical(activeLocationRequest, request)) {

          activeLocationRequest = null;
        }
      }
    }

    // ============================================
    // COMPLETE SERVICE SHUTDOWN
    // ============================================

    Future<void> shutdownService() async {

      if (isStopping) return;

      isStopping = true;

      trackingUserId = null;

      locationTimer?.cancel();

      locationTimer = null;

      try {

        if (dealerAttached) {

          await NearbyDealerBackgroundService
              .detachFromRunningService();

          dealerAttached = false;
        }

      } catch (error) {

        debugPrint(
          '[BACKGROUND] DEALER DETACH ERROR: $error',
        );
      }

      try {

        await activeLocationRequest;

        await database?.close();

        database = null;

      } catch (error) {

        debugPrint(
          '[BACKGROUND] DATABASE CLOSE ERROR: $error',
        );

      } finally {

        await service.stopSelf();

        debugPrint(
          '[BACKGROUND] SHARED SERVICE STOPPED',
        );
      }
    }

    // ============================================
    // UPDATE FOREGROUND SERVICE NOTIFICATION
    // ============================================

    Future<void> updateForegroundNotification({

      required bool employeeEnabled,

      required bool dealerEnabled,

    }) async {

      if (service is! AndroidServiceInstance) {

        return;
      }

      final mode =
          '$employeeEnabled:$dealerEnabled';

      if (lastNotificationMode == mode) {

        return;
      }

      String content;

      if (employeeEnabled && dealerEnabled) {

        content =
            'Location tracking and dealer alerts are active';

      } else if (employeeEnabled) {

        content =
            'Employee location tracking is active';

      } else {

        content =
            'Nearby dealer monitoring is active';
      }

      await service.setForegroundNotificationInfo(

        title: 'Solufine',

        content: content,
      );

      lastNotificationMode = mode;
    }

    // ============================================
    // SYNCHRONIZE INDEPENDENT MONITORING STATES
    // ============================================

    Future<void> synchronizeMonitoring() async {

      if (isStopping) return;

      final newTrackingUser =
          await _readTrackingUser();

      final activeDealerUser =
          await _readDealerUser();

      final employeeEnabled =
          newTrackingUser != null;

      final dealerEnabled =
          activeDealerUser != null &&
          service is AndroidServiceInstance;

      debugPrint(
        '========================================',
      );

      debugPrint(
        '[BACKGROUND] SYNC MONITORING STATE',
      );

      debugPrint(
        '[BACKGROUND] EMPLOYEE TRACKING: $employeeEnabled',
      );

      debugPrint(
        '[BACKGROUND] DEALER MONITORING: $dealerEnabled',
      );

      debugPrint(
        '========================================',
      );

      // ========================================
      // EMPLOYEE LOCATION TIMER
      // ========================================

      if (trackingUserId != newTrackingUser) {

        trackingUserId = newTrackingUser;

        locationTimer?.cancel();

        locationTimer = null;

        if (trackingUserId != null) {

          locationTimer = Timer.periodic(

            _trackingInterval,

            (_) {

              unawaited(
                runLocationCheck(),
              );
            },
          );

          debugPrint(
            '[BACKGROUND] 5 MINUTE TRACKING TIMER STARTED',
          );

        } else {

          debugPrint(
            '[BACKGROUND] EMPLOYEE TRACKING TIMER STOPPED',
          );
        }
      }

      // ========================================
      // DEALER MONITORING
      // ========================================

      if (dealerEnabled && !dealerAttached) {

        await NearbyDealerBackgroundService
            .attachToRunningService(service);

        dealerAttached = true;

        debugPrint(
          '[BACKGROUND] DEALER MONITORING ATTACHED',
        );

      } else if (!dealerEnabled && dealerAttached) {

        await NearbyDealerBackgroundService
            .detachFromRunningService();

        dealerAttached = false;

        debugPrint(
          '[BACKGROUND] DEALER MONITORING DETACHED',
        );
      }

      // ========================================
      // STOP ONLY WHEN BOTH FEATURES ARE DISABLED
      // ========================================

      if (!employeeEnabled && !dealerEnabled) {

        // Recheck state before stopping.

        final currentTrackingUser =
            await _readTrackingUser();

        final currentDealerUser =
            await _readDealerUser();

        if (
          currentTrackingUser == null &&
          currentDealerUser == null
        ) {

          debugPrint(
            '[BACKGROUND] NO ACTIVE MONITORING',
          );

          await shutdownService();

          return;
        }

        // A feature was enabled during this transition.

        await synchronizeMonitoring();

        return;
      }

      await updateForegroundNotification(

        employeeEnabled: employeeEnabled,

        dealerEnabled: dealerEnabled,
      );
    }

    // ============================================
    // SERIALIZE MONITORING STATE CHANGES
    // ============================================

    void queueMonitoringSync() {

      stateTransition = stateTransition

          .then(
        (_) => synchronizeMonitoring(),
      )

          .catchError(
        (Object error, StackTrace stackTrace) {

          debugPrint(
            '[BACKGROUND] MONITORING SYNC ERROR: $error',
          );

          debugPrintStack(
            stackTrace: stackTrace,
          );
        },
      );
    }

    // ============================================
    // LISTEN TO STATE CHANGES
    // ============================================

    service.on(
      _monitoringChangedEvent,
    ).listen(
      (_) {

        queueMonitoringSync();
      },
    );

    service.on(
      'dealer_monitoring_stop',
    ).listen(
      (_) {

        queueMonitoringSync();
      },
    );

    // Compatibility with your old service event.
    // Do not blindly stop the shared service.

    service.on(
      'stopService',
    ).listen(
      (_) {

        queueMonitoringSync();
      },
    );

    // ============================================
    // SET AS FOREGROUND SERVICE
    // ============================================

    if (service is AndroidServiceInstance) {

      await service.setAsForegroundService();

      debugPrint(
        '[BACKGROUND] ANDROID FOREGROUND MODE ACTIVE',
      );
    }

    // ============================================
    // RESTORE MONITORING STATE
    // ============================================

    queueMonitoringSync();
  }

  // ==============================================
  // IOS BACKGROUND
  // ==============================================

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(
    ServiceInstance service,
  ) async {

    return true;
  }

  // ==============================================
  // DISTANCE CALCULATION
  // ==============================================

  static double _calculateDistanceInMeters(

    double latitude1,

    double longitude1,

    double latitude2,

    double longitude2,

  ) {

    const earthRadius = 6371000.0;

    final lat1 =
        latitude1 * math.pi / 180;

    final lat2 =
        latitude2 * math.pi / 180;

    final deltaLat =
        (latitude2 - latitude1) *
            math.pi / 180;

    final deltaLongitude =
        (longitude2 - longitude1) *
            math.pi / 180;

    final a =
        math.sin(deltaLat / 2) *
            math.sin(deltaLat / 2) +

        math.cos(lat1) *
            math.cos(lat2) *

            math.sin(deltaLongitude / 2) *
            math.sin(deltaLongitude / 2);

    final safeA =
        a.clamp(0.0, 1.0).toDouble();

    final c =
        2 *
        math.atan2(
          math.sqrt(safeA),
          math.sqrt(1 - safeA),
        );

    return earthRadius * c;
  }
}