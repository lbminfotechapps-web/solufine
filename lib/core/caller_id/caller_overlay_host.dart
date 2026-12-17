import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'caller_screening_callback.dart';

// ============================================================
// MANUALLY CLOSED CALL SESSION
// ============================================================

const String callerClosedSessionKey =
    'solufine_caller_closed_session';

// ============================================================
// READ CALLER DATA - NO AUTOMATIC EXPIRY
// ============================================================

Future<Map<String, dynamic>?> readCallerCard() async {
  final prefs = SharedPreferencesAsync();

  final enabled =
      await prefs.getBool(CallerStorageKeys.enabled) ??
      false;

  if (!enabled) return null;

  final owner = await prefs.getString(
    CallerStorageKeys.owner,
  );

  final data = await readCallerJson(
    CallerStorageKeys.overlayData,
  );

  if (data == null ||
      owner == null ||
      owner.isEmpty ||
      data['owner'] != owner ||
      data['id'] is! String ||
      data['session_id'] is! String ||
      data['generation'] is! int ||
      data['caller'] is! Map) {
    return null;
  }

  final closedSession = await prefs.getString(
    callerClosedSessionKey,
  );

  if (closedSession == data['session_id']) {
    return null;
  }

  // No expiry validation.
  // Card remains until manually closed.

  return data;
}

// ============================================================
// PERSISTENT OVERLAY CONTROLLER
// ============================================================

class CallerOverlayHost {
  Future<bool>? _starting;

  static bool get isAndroid =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  Future<bool> isRunning() async {
    if (!isAndroid) return false;

    try {
      return await FlutterOverlayWindow.isActive();
    } catch (_) {
      return false;
    }
  }

  // ==========================================================
  // START OVERLAY SERVICE
  // ==========================================================

  Future<bool> ensureRunning() async {
    if (!isAndroid) return false;

    final existing = _starting;

    if (existing != null) return existing;

    final task = _startInternal();

    _starting = task;

    try {
      return await task;
    } finally {
      if (identical(_starting, task)) {
        _starting = null;
      }
    }
  }

  Future<bool> _startInternal() async {
    try {
      if (!await FlutterOverlayWindow.isPermissionGranted()) {
        debugPrint('[OVERLAY HOST] Permission missing');
        return false;
      }

      if (await isRunning()) return true;

      // Prepare foreground service while application
      // is visible.

      if (WidgetsBinding.instance.lifecycleState !=
          AppLifecycleState.resumed) {
        return false;
      }

      final views =
          WidgetsBinding.instance.platformDispatcher.views;

      if (views.isEmpty) return false;

      final view = views.first;
      final density = view.devicePixelRatio;

      if (density <= 0 ||
          view.physicalSize.isEmpty) {
        return false;
      }

      final screenWidth =
          view.physicalSize.width / density;

      final screenHeight =
          view.physicalSize.height / density;

      // ======================================================
      // COMPACT CENTERED WINDOW SIZE
      // ======================================================

      final widthDp =
          (screenWidth - 28)
              .clamp(1.0, 350.0)
              .round();

      final heightDp =
          (screenHeight * 0.42)
              .clamp(1.0, 340.0)
              .round();

      final widthPx =
          (widthDp * density).round();

      final heightPx =
          (heightDp * density).round();

      await FlutterOverlayWindow.showOverlay(
        width: widthPx,

        height: heightPx,

        // CENTER OF MOBILE SCREEN.

        alignment: OverlayAlignment.center,

        // Allow moving the card if it covers
        // native phone controls.

        enableDrag: true,

        flag: OverlayFlag.defaultFlag,

        visibility:
            NotificationVisibility.visibilitySecret,

        overlayTitle: 'Solufine Caller ID',

        overlayContent:
            'Dealer caller identification is active',
      );

      // ======================================================
      // WAIT FOR OVERLAY SERVICE INITIALIZATION
      // ======================================================

      for (int i = 0; i < 50; i++) {
        await Future<void>.delayed(
          const Duration(milliseconds: 50),
        );

        if (!await isRunning()) continue;

        final hidden =
            await FlutterOverlayWindow.setOverlayVisible(
          visible: false,
        );

        if (hidden != true) continue;

        // Center relative to native center gravity.
        // This newer API accepts dp dimensions.

        final positioned =
            await FlutterOverlayWindow.updateOverlay(
          x: 0,
          y: 0,
          width: widthDp,
          height: heightDp,
          enableDrag: true,
        );

        debugPrint(
          '[OVERLAY HOST] Center configured: $positioned',
        );

        debugPrint(
          '[OVERLAY HOST] Foreground service ready',
        );

        return true;
      }

      await stop();

      return false;

    } catch (error, stackTrace) {
      debugPrint(
        '[OVERLAY HOST] Start error: $error',
      );

      debugPrintStack(stackTrace: stackTrace);

      await stop();

      return false;
    }
  }

  // ==========================================================
  // SHOW EXISTING FLOATING WINDOW
  // ==========================================================

  Future<bool> show() async {
    if (!isAndroid) return false;

    try {
      if (!await ensureRunning()) {
        debugPrint(
          '[OVERLAY HOST] Foreground service unavailable',
        );

        return false;
      }

      final shown =
          await FlutterOverlayWindow.setOverlayVisible(
        visible: true,
      );

      debugPrint(
        '[OVERLAY HOST] Window visible: $shown',
      );

      return shown == true;

    } catch (error) {
      debugPrint(
        '[OVERLAY HOST] Show error: $error',
      );

      return false;
    }
  }

  // ==========================================================
  // HIDE WITHOUT STOPPING SERVICE
  // ==========================================================

  Future<void> hide() async {
    if (!isAndroid) return;

    try {
      if (!await isRunning()) return;

      final hidden =
          await FlutterOverlayWindow.setOverlayVisible(
        visible: false,
      );

      if (hidden == true) {
        debugPrint(
          '[OVERLAY HOST] Hidden; service retained',
        );

        return;
      }

    } catch (error) {
      debugPrint(
        '[OVERLAY HOST] Hide error: $error',
      );
    }

    // Safety fallback if native window cannot be hidden.

    await stop();
  }

  // ==========================================================
  // STOP ONLY ON LOGOUT / DISABLE
  // ==========================================================

  Future<void> stop() async {
    if (!isAndroid) return;

    try {
      if (await isRunning()) {
        await FlutterOverlayWindow.closeOverlay();
      }

      debugPrint(
        '[OVERLAY HOST] Service stopped',
      );

    } catch (error) {
      debugPrint(
        '[OVERLAY HOST] Stop error: $error',
      );
    }
  }
}

// ============================================================
// CLOSE CURRENT CALLER CARD MANUALLY
// ============================================================

Future<bool> closeCallerCard({
  required Map<String, dynamic> payload,
  required CallerOverlayHost host,
  bool clearPendingAction = true,
}) async {
  final prefs = SharedPreferencesAsync();

  final current = await readCallerCard();

  if (current == null ||
      current['owner'] != payload['owner'] ||
      current['session_id'] != payload['session_id']) {
    return false;
  }

  final sessionId =
      current['session_id'] as String;

  // Prevent late API response from reopening the card.

  await prefs.setString(
    callerClosedSessionKey,
    sessionId,
  );

  if (clearPendingAction) {
    final action = await readCallerJson(
      CallerStorageKeys.pendingAction,
    );

    if (action?['session_id'] == sessionId) {
      await prefs.remove(
        CallerStorageKeys.pendingAction,
      );
    }
  }

  final latest = await readCallerJson(
    CallerStorageKeys.overlayData,
  );

  if (latest?['session_id'] == sessionId) {
    await prefs.remove(
      CallerStorageKeys.overlayData,
    );
  }

  if (await readCallerCard() == null) {
    await host.hide();
  }

  debugPrint(
    '[OVERLAY HOST] Caller card manually closed',
  );

  return true;
}