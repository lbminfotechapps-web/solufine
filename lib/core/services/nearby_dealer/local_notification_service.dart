import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:solufine/core/services/nearby_dealer/dealer_notification_service.dart';
import 'package:solufine/core/services/nearby_dealer/dealer_alert_controller.dart';

class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance =
      LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void>? _initializationFuture;

  int _notificationId = 10000;

  static const String channelId =
      'solufine_notifications_v2';

  static const String channelName =
      'Solufine Notifications';

  FlutterLocalNotificationsPlugin get plugin =>
      _notifications;

  // ==============================================
  // CHECK PLATFORM
  // ==============================================

  bool get _isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  // ==============================================
  // INITIALIZE LOCAL NOTIFICATIONS
  // ==============================================

  Future<void> initialize() async {
    if (!_isSupported || _initialized) return;

    if (_initializationFuture != null) {
      await _initializationFuture;
      return;
    }

    _initializationFuture = _initializeInternal();

    try {
      await _initializationFuture;
    } finally {
      _initializationFuture = null;
    }
  }

  Future<void> _initializeInternal() async {
    try {
      const androidSettings =
          AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );

      const iosSettings =
          DarwinInitializationSettings(
        requestAlertPermission: false,

        requestBadgePermission: false,

        requestSoundPermission: false,

        defaultPresentAlert: true,

        defaultPresentBadge: true,

        defaultPresentSound: true,

        defaultPresentBanner: true,

        defaultPresentList: true,
      );

      const settings = InitializationSettings(
        android: androidSettings,

        iOS: iosSettings,
      );

      // ============================================
      // INITIALIZE PLUGIN
      // ============================================

      await _notifications.initialize(
        settings: settings,

        onDidReceiveNotificationResponse:
            _onNotificationResponse,
      );

      // ============================================
      // CREATE GENERAL NOTIFICATION CHANNEL
      // ============================================

      const androidChannel = AndroidNotificationChannel(
        channelId,
        channelName,

        description: 'General Solufine notifications',

        importance: Importance.max,

        playSound: true,

        enableVibration: true,

        showBadge: true,
      );

      await _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(androidChannel);

      // ============================================
      // CREATE NEARBY DEALER CHANNEL
      // ============================================

      await DealerNotificationService.initialize();

      _initialized = true;

      debugPrint(
        '[LOCAL NOTIFICATION] Initialized successfully',
      );
    } catch (e, stackTrace) {
      _initialized = false;

      debugPrint(
        '[LOCAL NOTIFICATION] Initialization error: $e',
      );

      debugPrintStack(stackTrace: stackTrace);

      rethrow;
    }
  }

  // ==============================================
  // REQUEST NOTIFICATION PERMISSION
  // ==============================================

  Future<void> requestPermission() async {
    if (!_isSupported) return;

    await initialize();

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      final granted =
          await androidPlugin?.requestNotificationsPermission();

      debugPrint(
        '[LOCAL NOTIFICATION] Android permission: $granted',
      );
    } else if (
        defaultTargetPlatform == TargetPlatform.iOS) {
      final granted = await _notifications
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,

            badge: true,

            sound: true,
          );

      debugPrint(
        '[LOCAL NOTIFICATION] iOS permission: $granted',
      );
    }
  }

  // ==============================================
  // CHECK NOTIFICATION PERMISSION
  // ==============================================

  Future<bool> areNotificationsEnabled() async {
    if (!_isSupported) return false;

    await initialize();

    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _notifications
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.areNotificationsEnabled() ??
          false;
    }

    final permissions = await _notifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.checkPermissions();

    return permissions?.isEnabled ?? false;
  }

  // ==============================================
  // SHOW NORMAL NOTIFICATION
  // ==============================================

  Future<void> showNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    if (!_isSupported) return;

    try {
      await initialize();

      final id = _notificationId++;

      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,

        channelDescription:
            'General Solufine notifications',

        importance: Importance.max,

        priority: Priority.max,

        playSound: true,

        enableVibration: true,

        enableLights: true,

        autoCancel: true,

        ongoing: false,

        onlyAlertOnce: false,

        showWhen: true,

        channelShowBadge: true,

        visibility: NotificationVisibility.public,

        category: AndroidNotificationCategory.message,

        icon: '@mipmap/ic_launcher',

        styleInformation:
            BigTextStyleInformation(''),
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,

        presentBadge: true,

        presentSound: true,

        presentBanner: true,

        presentList: true,

        interruptionLevel: InterruptionLevel.active,
      );

      const details = NotificationDetails(
        android: androidDetails,

        iOS: iosDetails,
      );

      final payload = jsonEncode(
        data ?? <String, dynamic>{},
      );

      await _notifications.show(
        id: id,

        title: title,

        body: body,

        notificationDetails: details,

        payload: payload,
      );

      debugPrint(
        '[LOCAL NOTIFICATION] Notification displayed: $title',
      );
    } catch (e, stackTrace) {
      debugPrint(
        '[LOCAL NOTIFICATION] Show error: $e',
      );

      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // ==============================================
  // SHOW NEARBY DEALER NOTIFICATION
  // ==============================================

  Future<void> showNearbyDealerNotification({
    required int dealerCount,
  }) async {
    if (!_isSupported || dealerCount <= 0) return;

    await initialize();

    debugPrint(
      '[LOCAL NOTIFICATION] Nearby dealer count: $dealerCount',
    );

    await DealerNotificationService
        .showNearbyDealerNotification(dealerCount);
  }

  // ==============================================
  // NOTIFICATION CLICK CALLBACK
  // ==============================================

  void _onNotificationResponse(
    NotificationResponse response,
  ) {
    final payload = response.payload;

    debugPrint(
      '[LOCAL NOTIFICATION] Notification clicked',
    );

    debugPrint(
      '[LOCAL NOTIFICATION] Payload: $payload',
    );

    if (payload == null || payload.isEmpty) {
      return;
    }

    // ============================================
    // NEARBY DEALER NOTIFICATION
    // ============================================

    if (payload ==
        DealerNotificationService.notificationPayload) {
      debugPrint(
        '[NEARBY DEALER] Notification clicked',
      );

      DealerAlertController.instance
          .onNotificationTap(payload);

      return;
    }

    // ============================================
    // NORMAL FCM NOTIFICATION
    // ============================================

    try {
      final decoded = jsonDecode(payload);

      if (decoded is Map) {
        final data =
            Map<String, dynamic>.from(decoded);

        debugPrint(
          '[LOCAL NOTIFICATION] FCM data: $data',
        );

        // Add your existing
        // NotificationNavigationService
        // navigation implementation here.
      }
    } catch (e) {
      debugPrint(
        '[LOCAL NOTIFICATION] Payload error: $e',
      );
    }
  }

  // ==============================================
  // CHECK NOTIFICATION LAUNCH
  // ==============================================

  Future<bool> wasLaunchedByDealerNotification() async {
    if (!_isSupported) return false;

    await initialize();

    final launchDetails =
        await _notifications
            .getNotificationAppLaunchDetails();

    if (launchDetails?.didNotificationLaunchApp != true) {
      return false;
    }

    final payload =
        launchDetails?.notificationResponse?.payload;

    return payload ==
        DealerNotificationService.notificationPayload;
  }

  // ==============================================
  // TEST NORMAL LOCK SCREEN NOTIFICATION
  // ==============================================

  Future<void> testLockScreenNotification() async {
    if (!_isSupported) return;

    await initialize();

    debugPrint(
      '[LOCK SCREEN TEST] Lock your screen now',
    );

    await Future.delayed(
      const Duration(seconds: 10),
    );

    debugPrint(
      '[LOCK SCREEN TEST] Sending notification',
    );

    await showNotification(
      title: 'Solufine Lock Screen Test',

      body: 'Notification received successfully.',
    );
  }

  // ==============================================
  // TEST DEALER LOCK SCREEN NOTIFICATION
  // ==============================================

  Future<void> testDealerLockScreenNotification() async {
    if (!_isSupported) return;

    await initialize();

    debugPrint(
      '[DEALER TEST] Lock your screen now',
    );

    await Future.delayed(
      const Duration(seconds: 10),
    );

    debugPrint(
      '[DEALER TEST] Sending nearby dealer notification',
    );

    await showNearbyDealerNotification(
      dealerCount: 3,
    );
  }

  // ==============================================
  // CANCEL PARTICULAR NOTIFICATION
  // ==============================================

  Future<void> cancelNotification(int id) async {
    if (!_isSupported) return;

    await initialize();

    await _notifications.cancel(
      id: id,
    );
  }

  // ==============================================
  // CANCEL NEARBY DEALER NOTIFICATION
  // ==============================================

  Future<void> cancelNearbyDealerNotification() async {
    if (!_isSupported) return;

    await DealerNotificationService.cancelNotification();
  }

  // ==============================================
  // CANCEL ALL NOTIFICATIONS
  // ==============================================

  Future<void> cancelAllNotifications() async {
    if (!_isSupported) return;

    await initialize();

    await _notifications.cancelAll();
  }
}