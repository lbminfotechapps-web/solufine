import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'caller_screening_stub.dart'
    if (dart.library.io) 'caller_screening_android.dart'
    as platform;

// ==========================================
// TEMPORARY STORAGE KEYS
// ==========================================

class CallerStorageKeys {
  static const enabled =
      'solufine_caller_id_enabled';

  static const owner =
      'solufine_caller_session_owner';

  static const pendingCall =
      'solufine_pending_call';

  static const overlayData =
      'solufine_caller_overlay_data';

  static const pendingAction =
      'solufine_caller_pending_action';
}

// ==========================================
// SCREENED CALLER DATA
// ==========================================

class ScreenedCallerData {
  final String mobile;
  final String direction;
  final DateTime capturedAt;

  const ScreenedCallerData({
    required this.mobile,
    required this.direction,
    required this.capturedAt,
  });
}

// ==========================================
// SCREENING LISTENER
// ==========================================

class CallerScreeningListener {
  StreamSubscription<String>? _subscription;

  bool get isAndroid => platform.isSupported;

  bool get isRoleGranted {
    try {
      return platform.isRoleGranted();
    } catch (error) {
      debugPrint('[SCREENING] Role error: $error');
      return false;
    }
  }

  bool requestRole() {
    try {
      return platform.requestRole();
    } catch (error) {
      debugPrint('[SCREENING] Request error: $error');
      return false;
    }
  }

  Future<void> start({
    required void Function(ScreenedCallerData) onCaller,
  }) async {
    if (!isAndroid) return;

    await stop();

    debugPrint('[SCREENING] Starting listener');

    debugPrint(
      '[SCREENING] Role granted: $isRoleGranted',
    );

    try {
      _subscription = platform.screenedNumbers().listen(
        (mobile) {
          debugPrint('[SCREENING] Dart callback received');

          if (mobile.trim().isEmpty) {
            debugPrint('[SCREENING] Empty mobile number');
            return;
          }

          onCaller(
            ScreenedCallerData(
              mobile: mobile,
              direction: 'incoming',
              capturedAt: DateTime.now(),
            ),
          );

          debugPrint('[SCREENING] Caller passed to service');
        },

        onError: (Object error, StackTrace stackTrace) {
          debugPrint('[SCREENING] Stream error: $error');
          debugPrintStack(stackTrace: stackTrace);
        },

        onDone: () {
          _subscription = null;
          debugPrint('[SCREENING] Stream closed');
        },
      );

      debugPrint('[SCREENING] Listener registered');

    } catch (error, stackTrace) {
      debugPrint('[SCREENING] Initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> stop() async {
    final subscription = _subscription;
    _subscription = null;

    await subscription?.cancel();
  }
}

// ==========================================
// READ TEMPORARY JSON
// ==========================================

Future<Map<String, dynamic>?> readCallerJson(
  String key,
) async {
  try {
    final prefs = SharedPreferencesAsync();

    final raw = await prefs.getString(key);

    if (raw == null || raw.isEmpty) {
      return null;
    }

    final decoded = jsonDecode(raw);

    if (decoded is! Map) {
      return null;
    }

    return Map<String, dynamic>.from(decoded);

  } catch (error) {
    debugPrint(
      '[CALLER STORAGE] Read error: ${error.runtimeType}',
    );

    return null;
  }
}