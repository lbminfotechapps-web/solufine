import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:solufine/core/services/nearby_dealer/dealer_unlock_bridge.dart';
import 'dealer_ask_later_service.dart';
import 'nearby_dealer_api.dart';
import 'nearby_dealer_service.dart';
import 'nearby_dealer_dialog.dart';
import 'dealer_notification_service.dart';

class DealerAlertController
    with WidgetsBindingObserver {

  DealerAlertController._();

  static final DealerAlertController instance =
      DealerAlertController._();

  // ==============================================
  // SERVICES
  // ==============================================

  final NearbyDealerService _service =
      NearbyDealerService.instance;

  final NearbyDealerApi _api =
      NearbyDealerApi();

  // ==============================================
  // NAVIGATION
  // ==============================================

  GlobalKey<NavigatorState>? _navigatorKey;

  VoidCallback? _onOpenDealerList;

  bool Function()? _canShowDialog;

  // ==============================================
  // VARIABLES
  // ==============================================

  Timer? _timer;

  bool _initialized = false;

  bool _isChecking = false;

  bool _isDialogShowing = false;

  bool _resumeCheckRequested = false;
  DateTime? _lastValidation;

  // ==============================================
  // INITIALIZE GLOBAL CONTROLLER
  // ==============================================

  void initialize({
    required GlobalKey<NavigatorState> navigatorKey,

    required VoidCallback onOpenDealerList,

    required bool Function() canShowDialog,
  }) {

    _navigatorKey = navigatorKey;

    _onOpenDealerList = onOpenDealerList;

    _canShowDialog = canShowDialog;

    if (_initialized) return;

    _initialized = true;

    WidgetsBinding.instance.addObserver(this);

    debugPrint(
      '========================================',
    );

    debugPrint(
      '[DEALER ALERT] Controller initialized',
    );

    debugPrint(
      '========================================',
    );

    // CHECK AUTOMATICALLY ON APPLICATION START

    if (isForeground) {

      _resumeCheckRequested = true;

      _startTimer();

      unawaited(checkPendingAlert());
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {

      if (!_initialized || !isForeground) return;

      _startTimer();

      unawaited(checkPendingAlert());
    });
  }

  // ==============================================
  // CHECK APPLICATION FOREGROUND
  // ==============================================

  bool get isForeground {

    return WidgetsBinding.instance.lifecycleState ==
        AppLifecycleState.resumed;
  }

  // ==============================================
  // APP LOCK / UNLOCK LIFECYCLE
  // ==============================================

  @override
  void didChangeAppLifecycleState(
    AppLifecycleState state,
  ) {

    debugPrint(
      '[DEALER ALERT] Lifecycle: $state',
    );

    if (state == AppLifecycleState.resumed) {

      debugPrint(
        '[DEALER ALERT] Application resumed',
      );

      // UNLOCK / APPLICATION RESUME

      _lastValidation = null;

      // REQUEST ONE FRESH API CHECK

      if (!_isDialogShowing) {

        _resumeCheckRequested = true;
      }

      _startTimer();

      unawaited(checkPendingAlert());

    } else {

      // SCREEN LOCKED OR APPLICATION IN BACKGROUND

      debugPrint(
        '[DEALER ALERT] Application not visible',
      );

      _stopTimer();
    }
  }

  // ==============================================
  // START FOREGROUND TIMER
  // ==============================================

  void _startTimer() {

    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 5),

      (_) {

        if (!_initialized || !isForeground) {
          return;
        }

        unawaited(checkPendingAlert());
      },
    );
  }

  // ==============================================
  // STOP FOREGROUND TIMER
  // ==============================================

  void _stopTimer() {

    _timer?.cancel();

    _timer = null;
  }

  // ==============================================
  // CHECK IF DIALOG CAN BE DISPLAYED
  // ==============================================

  bool _isReadyForDialog() {

    if (!_initialized || !isForeground) {
      return false;
    }

    if (!(_canShowDialog?.call() ?? false)) {
      return false;
    }

    final context =
        _navigatorKey?.currentState?.overlay?.context;

    return context != null && context.mounted;
  }

  // ==============================================
  // CHECK NEARBY DEALERS AND DISPLAY DIALOG
  // ==============================================


Future<void> checkPendingAlert({
  bool checkOnResume = false,
}) async {

  // ==============================================
  // CHECK RESUME REQUEST
  // ==============================================

  if (checkOnResume) {

    _resumeCheckRequested = true;

    _lastValidation = null;
  }

  // ==============================================
  // PREVENT MULTIPLE CHECKS
  // ==============================================

  if (!_initialized ||
      !isForeground ||
      _isChecking ||
      _isDialogShowing) {

    return;
  }

  if (!_isReadyForDialog()) return;

  _isChecking = true;

  try {

    // ============================================
    // GET CURRENT LOGIN USER
    // ============================================

    final userId =
        await _service.getActiveUser();

    if (userId == null ||
        userId.isEmpty ||
        userId == '0') {

      return;
    }

    // ============================================
    // NEW START: NATIVE POPUP NAVIGATION
    // ============================================

    bool openFromNativeOverlay = false;

    try {

      openFromNativeOverlay =
          await DealerUnlockBridgeForNearByDealer
              .consumeOpenRequest(userId);

    } catch (error) {

      debugPrint(
        '[DEALER ALERT] '
        'Native navigation error: $error',
      );
    }

    if (openFromNativeOverlay) {

      debugPrint(
        '[DEALER ALERT] '
        'Opening dealer list from native overlay',
      );

      if (await _service.getActiveUser() != userId) {

        return;
      }

      _resumeCheckRequested = false;

      try {

        await _service.clearPendingAlert(
          userId,
        );

      } catch (error) {

        debugPrint(
          '[DEALER ALERT] '
          'Pending alert cleanup error: $error',
        );
      }

      try {

        await DealerNotificationService
            .cancelNotification();

      } catch (error) {

        debugPrint(
          '[DEALER ALERT] '
          'Notification cancel error: $error',
        );
      }

      if (_initialized &&
          isForeground &&
          _isReadyForDialog() &&
          await _service.getActiveUser() == userId) {

        _onOpenDealerList?.call();
      }

      return;
    }


    // ============================================
    // EXISTING PENDING DEALER CHECK
    // ============================================

    final pendingCount =
        await _service.getPendingCount(userId);

    final forceCheck =
        _resumeCheckRequested;

    if (pendingCount <= 0 && !forceCheck) {

      return;
    }

    debugPrint(
      '[DEALER ALERT] Pending count: $pendingCount',
    );

    debugPrint(
      '[DEALER ALERT] Force check: $forceCheck',
    );

    // ============================================
    // PREVENT FREQUENT GPS AND API REQUESTS
    // ============================================

    final now = DateTime.now();

    if (_lastValidation != null &&
        now.difference(_lastValidation!) <
            const Duration(seconds: 30)) {

      return;
    }

    _lastValidation = now;

    // ============================================
    // CHECK GPS SERVICE
    // ============================================

    final gpsEnabled =
        await Geolocator.isLocationServiceEnabled();

    if (!gpsEnabled) {

      debugPrint(
        '[DEALER ALERT] GPS disabled',
      );

      return;
    }

    // ============================================
    // CHECK LOCATION PERMISSION
    // ============================================

    final permission =
        await Geolocator.checkPermission();

    if (permission != LocationPermission.always &&
        permission != LocationPermission.whileInUse) {

      debugPrint(
        '[DEALER ALERT] Location permission missing',
      );

      return;
    }

    // ============================================
    // GET CURRENT LOCATION
    // ============================================

    final position =
        await Geolocator.getCurrentPosition(

      locationSettings: const LocationSettings(

        accuracy: LocationAccuracy.high,

        timeLimit: Duration(seconds: 20),
      ),
    );

    // ============================================
    // VALIDATE GPS ACCURACY
    // ============================================

    if (!position.accuracy.isFinite ||
        position.accuracy < 0 ||
        position.accuracy > 100) {

      debugPrint(
        '[DEALER ALERT] Invalid GPS accuracy',
      );

      return;
    }

    // ============================================
    // VALIDATE COORDINATES
    // ============================================

    if (!position.latitude.isFinite ||
        !position.longitude.isFinite ||
        position.latitude < -90 ||
        position.latitude > 90 ||
        position.longitude < -180 ||
        position.longitude > 180 ||
        (position.latitude == 0 &&
            position.longitude == 0)) {

      debugPrint(
        '[DEALER ALERT] Invalid coordinates',
      );

      return;
    }

    // ============================================
    // VERIFY LOGIN SESSION
    // ============================================

    if (await _service.getActiveUser() != userId) {

      return;
    }

    if (!_isReadyForDialog()) {
      return;
    }

    // ============================================
    // CALL EXISTING NEARBY DEALER API
    // ============================================

    debugPrint(
      '[DEALER ALERT] API CALL START',
    );

    final dealers =
        await _api.getNearbyDealers(

      userId: userId,

      latitude: position.latitude,

      longitude: position.longitude,
    );

    debugPrint(
      '[DEALER ALERT] Nearby dealer count: '
      '${dealers.length}',
    );

    // ============================================
    // VERIFY CURRENT SESSION AGAIN
    // ============================================

    if (await _service.getActiveUser() != userId) {

      return;
    }

    if (!_isReadyForDialog()) {

      return;
    }

    _resumeCheckRequested = false;

    // ============================================
    // CHECK EMPTY DEALER LIST
    // ============================================

    final skipped = dealers.isNotEmpty && await DealerAskLaterService.isLocationSkipped(
        userId: userId, latitude: position.latitude, longitude: position.longitude,
      );
    if (!_isReadyForDialog() || await _service.getActiveUser() != userId) return;
    if (dealers.isEmpty || skipped) {

      debugPrint(
        '[DEALER ALERT] No nearby dealers',
      );

      await _service.clearPendingAlert(
        userId,
      );

      await DealerNotificationService
          .cancelNotification();

      return;
    }

    // ============================================
    // GET NAVIGATOR CONTEXT
    // ============================================

    final context =
        _navigatorKey
            ?.currentState
            ?.overlay
            ?.context;

    if (context == null || !context.mounted) {

      debugPrint(
        '[DEALER ALERT] Navigator unavailable',
      );

      _resumeCheckRequested = true;

      return;
    }

    // ============================================
    // DISPLAY EXISTING FLUTTER DIALOG
    // ============================================

    _isDialogShowing = true;

    final dialogFuture =
        NearbyDealerDialog.show(

      context: context,

      dealerCount: dealers.length,
      onAskLater: () => _service.askLater(
        userId: userId, latitude: position.latitude, longitude: position.longitude,
      ),
    );

    // ============================================
    // CANCEL LOCAL NOTIFICATION
    // ============================================

    try {

      await DealerNotificationService
          .cancelNotification();

    } catch (error) {

      debugPrint(
        '[DEALER ALERT] '
        'Notification cancel error: $error',
      );
    }

    // ============================================
    // HANDLE DIALOG BUTTON RESULT
    // ============================================

    final openDealerList =
        await dialogFuture;

    if (await _service.getActiveUser() != userId) {

      return;
    }

    await _service.clearPendingAlert(
      userId,
    );

    // ============================================
    // OPEN EXISTING DEALER LIST SCREEN
    // ============================================

    if (openDealerList &&
        _initialized &&
        isForeground) {

      _onOpenDealerList?.call();
    }

  } catch (error, stackTrace) {

    debugPrint(
      '[DEALER ALERT] ERROR: $error',
    );

    debugPrintStack(
      stackTrace: stackTrace,
    );

  } finally {

    _isChecking = false;

    _isDialogShowing = false;
  }
}




  // ==============================================
  // NOTIFICATION CLICK
  // ==============================================

  void onNotificationTap(String? payload) {

    if (payload !=
        DealerNotificationService.notificationPayload) {

      return;
    }

    debugPrint(
      '[DEALER ALERT] Notification clicked',
    );

    _resumeCheckRequested = true;

    _lastValidation = null;

    unawaited(checkPendingAlert());
  }

  // ==============================================
  // DISPOSE
  // ==============================================

  void dispose() {

    _initialized = false;

    _resumeCheckRequested = false;

    _lastValidation = null;

    _stopTimer();

    WidgetsBinding.instance.removeObserver(this);

    debugPrint(
      '[DEALER ALERT] Controller disposed',
    );
  }
}