import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class CallerNativeEvent {
  final String type;
  final String status;
  final String number;
  final String direction;
  final DateTime capturedAt;

  const CallerNativeEvent({
    required this.type,
    required this.status,
    required this.number,
    required this.direction,
    required this.capturedAt,
  });

  factory CallerNativeEvent.fromMap(
    Map<dynamic, dynamic> data,
  ) {
    final timestamp = data['timestamp'];

    return CallerNativeEvent(
      type: data['type']?.toString() ?? '',

      status: data['status']?.toString() ?? '',

      number: data['number']?.toString() ?? '',

      direction:
          data['direction']?.toString() ?? 'unknown',

      capturedAt: timestamp is num
          ? DateTime.fromMillisecondsSinceEpoch(
              timestamp.toInt(),
            )
          : DateTime.now(),
    );
  }
}

class CallerNativeBridge {
  static const MethodChannel _methodChannel =
      MethodChannel('solufine/caller_monitor');

  static const EventChannel _eventChannel =
      EventChannel('solufine/caller_events');

  static bool get isAndroid =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  // ==========================================================
  // RECEIVE PHONE STATE AND MOBILE NUMBER
  // ==========================================================

  static final Stream<CallerNativeEvent> stream =
      _eventChannel
          .receiveBroadcastStream()
          .where((event) => event is Map)
          .map<CallerNativeEvent>((event) {

    final data = CallerNativeEvent.fromMap(
      event as Map,
    );

    debugPrint(
      '[NATIVE CALLER] Type: ${data.type}',
    );

    debugPrint(
      '[NATIVE CALLER] Status: ${data.status}',
    );

    debugPrint(
      '[NATIVE CALLER] Direction: ${data.direction}',
    );

    debugPrint(
      '[NATIVE CALLER] Number available: '
      '${data.number.isNotEmpty}',
    );

    return data;
  });

  // ==========================================================
  // START MONITORING
  // ==========================================================

  static Future<bool> start() async {
    if (!isAndroid) return false;

    try {
      final requested =
          await _methodChannel.invokeMethod<bool>(
        'startMonitoring',
      );

      if (requested != true) return false;

      for (int i = 0; i < 20; i++) {
        if (await isRunning()) {

          debugPrint(
            '[NATIVE CALLER] Monitoring ready',
          );

          return true;
        }

        await Future<void>.delayed(
          const Duration(milliseconds: 100),
        );
      }

      return false;

    } catch (error, stackTrace) {

      debugPrint(
        '[NATIVE CALLER] Start error: $error',
      );

      debugPrintStack(stackTrace: stackTrace);

      return false;
    }
  }

  static Future<bool> isRunning() async {
    if (!isAndroid) return false;

    try {
      return await _methodChannel.invokeMethod<bool>(
            'isMonitoring',
          ) ??
          false;

    } catch (error) {

      debugPrint(
        '[NATIVE CALLER] Status error: $error',
      );

      return false;
    }
  }

  static Future<void> stop() async {
    if (!isAndroid) return;

    try {
      await _methodChannel.invokeMethod<bool>(
        'stopMonitoring',
      );

      debugPrint(
        '[NATIVE CALLER] Monitoring stopped',
      );

    } catch (error) {

      debugPrint(
        '[NATIVE CALLER] Stop error: $error',
      );
    }
  }
}