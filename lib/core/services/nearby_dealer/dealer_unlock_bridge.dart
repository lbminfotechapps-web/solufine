import 'dart:async';
import 'nearby_dealer_service.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class DealerUnlockBridgeForNearByDealer {
  DealerUnlockBridgeForNearByDealer._();

  static const MethodChannel _channel = MethodChannel('solufine/dealer_unlock');

  static bool _listening = false;

  static String choiceKey(String userId) =>
      'nearby_dealer_overlay_choice_$userId';

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  // ==========================================
  // CHECK NATIVE PLUGIN REGISTRATION
  // ==========================================

  static Future<bool> isNativePluginAvailable() async {
    if (!isSupported) return false;

    try {
      final permission = await _channel
          .invokeMethod<bool>('hasPermission')
          .timeout(const Duration(seconds: 5));

      debugPrint('[DEALER BRIDGE] NATIVE PLUGIN AVAILABLE');

      debugPrint('[DEALER BRIDGE] OVERLAY PERMISSION: $permission');

      // Even if permission is false, receiving a
      // response confirms the channel is registered.

      return true;
    } on MissingPluginException catch (error) {
      debugPrint('[DEALER BRIDGE] NATIVE PLUGIN NOT REGISTERED: $error');

      return false;
    } catch (error) {
      debugPrint('[DEALER BRIDGE] PLUGIN CHECK ERROR: $error');

      return false;
    }
  }

  // ==========================================
  // COMMON METHOD CHANNEL
  // ==========================================

  static Future<bool> _invokeBool(
    String method, [
    Map<String, dynamic>? arguments,
  ]) async {
    if (!isSupported) return false;

    try {
      final result = await _channel.invokeMethod<bool>(method, arguments);

      debugPrint('[DEALER BRIDGE] $method = $result');

      return result ?? false;
    } on MissingPluginException catch (error) {
      debugPrint(
        '[DEALER BRIDGE] MISSING PLUGIN OR METHOD: '
        '$method | $error',
      );

      return false;
    } catch (error, stackTrace) {
      debugPrint('[DEALER BRIDGE] METHOD ERROR: $method | $error');

      debugPrintStack(stackTrace: stackTrace);

      return false;
    }
  }

  // ==========================================
  // CHECK OVERLAY PERMISSION
  // ==========================================

  static Future<bool> hasPermission() {
    return _invokeBool('hasPermission');
  }

  // ==========================================
  // ENABLE OVERLAY
  // ==========================================

  // A restarted service can restore consent without launching Settings.
  static Future<bool> restoreOverlay(String userId, bool? consent) {
    if (consent != true) return Future.value(false);
    return _invokeBool('enableOverlay', {
      'userId': userId,
      'requestPermission': false,
    });
  }

  static Future<bool> enableOverlay(String userId) {
    return _invokeBool('enableOverlay', {'userId': userId});
  }

  // ==========================================
  // DISABLE OVERLAY
  // ==========================================

  static Future<bool> disableOverlay() {
    return _invokeBool('disableOverlay');
  }

  // ==========================================
  // CHECK DEVICE UNLOCK STATUS
  // ==========================================

  static Future<bool> isDeviceUnlocked() {
    return _invokeBool('isDeviceUnlocked');
  }

  // ==========================================
  // SCREEN LOCK AND UNLOCK LISTENER
  // ==========================================

  static Future<void> listenForScreenEvents({
    required Future<void> Function() onUnlocked,

    Future<void> Function()? onLocked,
  }) async {
    if (!isSupported || _listening) {
      return;
    }

    final nativeAvailable = await isNativePluginAvailable();

    if (!nativeAvailable) {
      throw StateError('Dealer native plugin is unavailable');
    }

    _channel.setMethodCallHandler((MethodCall call) async {
      if (!_listening) return null;

      debugPrint('[DEALER BRIDGE] EVENT: ${call.method}');

      switch (call.method) {
        case 'askLater':
          final args = call.arguments as Map;
          final service = NearbyDealerService.instance;
          final userId = args['userId'] as String;
          if (await service.getActiveUser() != userId) {
            throw StateError('Dealer account changed');
          }
          await service.askLater(
            userId: userId,
            latitude: args['latitude'] as double,
            longitude: args['longitude'] as double,
          );
          return true;

        case 'onScreenLocked':
          if (onLocked != null) {
            unawaited(_runCallback(onLocked));
          }

          break;

        case 'onScreenUnlocked':
          unawaited(_runCallback(onUnlocked));

          break;

        default:
          debugPrint(
            '[DEALER BRIDGE] UNKNOWN EVENT: '
            '${call.method}',
          );
      }
    });

    try {
      _listening = true;

      final started = await _channel
          .invokeMethod<bool>('startListening')
          .timeout(const Duration(seconds: 5));

      if (started != true) {
        throw StateError('Native screen receiver failed to start');
      }

      debugPrint('[DEALER BRIDGE] SCREEN LISTENER REGISTERED');
    } catch (error) {
      _listening = false;

      _channel.setMethodCallHandler(null);

      debugPrint('[DEALER BRIDGE] SCREEN LISTENER FAILED: $error');

      rethrow;
    }
  }

  // ==========================================
  // EXECUTE CALLBACK SAFELY
  // ==========================================

  static Future<void> _runCallback(Future<void> Function() callback) async {
    try {
      await callback();
    } catch (error, stackTrace) {
      debugPrint('[DEALER BRIDGE] CALLBACK ERROR: $error');

      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // ==========================================
  // STOP SCREEN LISTENER
  // ==========================================

  static Future<void> stopListening() async {
    if (!isSupported) return;

    _listening = false;

    try {
      await _invokeBool('stopListening');
    } finally {
      _channel.setMethodCallHandler(null);
    }

    debugPrint('[DEALER BRIDGE] SCREEN LISTENER STOPPED');
  }

  // ==========================================
  // CHECK NATIVE OVERLAY CONDITIONS
  // ==========================================

  static Future<bool> canShowOverlay(String userId) {
    return _invokeBool('canShowOverlay', {'userId': userId});
  }

  // ==========================================
  // SHOW NATIVE OVERLAY
  // ==========================================

  static Future<bool> showDealerOverlay({
    required int dealerCount,
    String? themeId,
    required double latitude,
    required double longitude,

    required String userId,
  }) {
    if (dealerCount <= 0) {
      return Future.value(false);
    }

    return _invokeBool('showDealerOverlay', {
      'dealerCount': dealerCount,
      'themeId': themeId,
      'latitude': latitude,
      'longitude': longitude,
      'userId': userId,
    });
  }

  // ==========================================
  // SHOW NOTIFICATION
  // ==========================================

  static Future<bool> showDealerNotification({required int dealerCount}) {
    if (dealerCount <= 0) {
      return Future.value(false);
    }

    return _invokeBool('showDealerNotification', {'dealerCount': dealerCount});
  }

  // ==========================================
  // CHECK NOTIFICATION PERMISSION
  // ==========================================

  static Future<bool> areNotificationsEnabled() {
    return _invokeBool('areNotificationsEnabled');
  }

  // ==========================================
  // CANCEL NOTIFICATION
  // ==========================================

  static Future<bool> cancelDealerNotification() {
    return _invokeBool('cancelDealerNotification');
  }

  // ==========================================
  // OPEN DEALER LIST REQUEST
  // ==========================================

  static Future<bool> consumeOpenRequest(String userId) {
    return _invokeBool('consumeOpenRequest', {'userId': userId});
  }

  // ==========================================
  // CLEAR DEALER REQUEST
  // ==========================================

  static Future<bool> clearOpenRequest() {
    return _invokeBool('clearOpenRequest');
  }
}
