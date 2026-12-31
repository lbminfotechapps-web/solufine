import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:solufine/core/services/nearby_dealer/local_notification_service.dart';

class DealerNotificationService {
  DealerNotificationService._();

  static final FlutterLocalNotificationsPlugin _notifications =
      LocalNotificationService.instance.plugin;

  static const int notificationId = 8001;

  static const String channelId =
      'nearby_dealer_alerts_v2';

  static const String channelName =
      'Nearby Dealer Alerts';

  static const String notificationPayload =
      'nearby_dealer_alert';

  static bool _initialized = false;

  // ==========================================
  // CHECK PLATFORM
  // ==========================================

  static bool get _isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  // ==========================================
  // INITIALIZE NOTIFICATION CHANNEL
  // ==========================================

  static Future<void> initialize() async {
    if (!_isSupported || _initialized) return;

    const androidChannel = AndroidNotificationChannel(
      channelId,
      channelName,

      description:
          'Notifications when nearby dealers are available',

      importance: Importance.max,

      playSound: true,

      enableVibration: true,

      showBadge: true,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    _initialized = true;

    debugPrint(
      '[DEALER NOTIFICATION] Channel initialized',
    );
  }

  // ==========================================
  // SHOW NEARBY DEALER NOTIFICATION
  // ==========================================

  static Future<void> showNearbyDealerNotification(
    int dealerCount,
  ) async {
    if (!_isSupported || dealerCount <= 0) return;

    try {
      await LocalNotificationService.instance.initialize();

      await initialize();

      final String title = 'Nearby Dealer Alert';

      final String body = dealerCount == 1
          ? '1 dealer is available near your location.'
          : '$dealerCount dealers are available near your location.';

      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,

        channelDescription:
            'Notifications when nearby dealers are available',

        importance: Importance.max,

        priority: Priority.max,

        playSound: true,

        enableVibration: true,

        enableLights: true,

        visibility: NotificationVisibility.public,

        category: AndroidNotificationCategory.message,

        autoCancel: true,

        ongoing: false,

        onlyAlertOnce: false,

        showWhen: true,

        channelShowBadge: true,

        styleInformation: BigTextStyleInformation(''),

        icon: '@mipmap/ic_launcher',
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,

        presentBadge: true,

        presentSound: true,

        presentBanner: true,

        presentList: true,

        interruptionLevel: InterruptionLevel.active,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      debugPrint(
        '[DEALER NOTIFICATION] Sending notification',
      );

      await _notifications.show(
        id: notificationId,

        title: title,

        body: body,

        notificationDetails: notificationDetails,

        payload: notificationPayload,
      );

      debugPrint(
        '[DEALER NOTIFICATION] Successfully displayed '
        '$dealerCount nearby dealers',
      );
    } catch (e, stackTrace) {
      debugPrint(
        '[DEALER NOTIFICATION] Error: $e',
      );

      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // ==========================================
  // CHECK NOTIFICATION PERMISSION
  // ==========================================

  static Future<bool> areNotificationsEnabled() async {
    if (!_isSupported) return false;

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

  // ==========================================
  // CANCEL NEARBY DEALER NOTIFICATION
  // ==========================================

  static Future<void> cancelNotification() async {
    if (!_isSupported) return;

    try {
      await LocalNotificationService.instance.initialize();

      await _notifications.cancel(
        id: notificationId,
      );

      debugPrint(
        '[DEALER NOTIFICATION] Cancelled',
      );
    } catch (e) {
      debugPrint(
        '[DEALER NOTIFICATION] Cancel error: $e',
      );
    }
  }
}