import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:solufine/core/utility/location_util.dart';

import 'caller_id_service.dart';
import 'caller_id_overlay_window.dart';
import 'caller_overlay_host.dart';
import 'caller_screening_callback.dart';
import 'dealer_caller_data.dart';

class CallerIdNavigation {
  final CallerIdService service;

  CallerIdNavigation({required this.service});

  GoRouter? _router;
  GlobalKey<NavigatorState>? _navigatorKey;

  Timer? _timer;

  bool _busy = false;

  final SharedPreferencesAsync _prefs =
      SharedPreferencesAsync();

  // ==========================================================
  // START NAVIGATION LISTENER
  // ==========================================================

  void start({
    required GoRouter router,
    required GlobalKey<NavigatorState> navigatorKey,
  }) {
    _router = router;
    _navigatorKey = navigatorKey;

    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(milliseconds: 800),
      (_) => unawaited(_checkPendingAction()),
    );

    debugPrint('[CALLER NAV] Listener started');
  }

  // ==========================================================
  // CHECK NAVIGATION AVAILABILITY
  // ==========================================================

  bool get _canNavigate {
    final context = _navigatorKey?.currentContext;

    return _router != null &&
        context != null &&
        context.mounted &&
        service.enabled &&
        !service.callActive &&
        WidgetsBinding.instance.lifecycleState ==
            AppLifecycleState.resumed;
  }

  // ==========================================================
  // VALIDATE CURRENT SESSION
  // ==========================================================

  Future<bool> _validSession(
    String owner, {
    int? generation,
  }) async {
    if (!_canNavigate ||
        owner.isEmpty ||
        owner != service.owner ||
        (generation != null &&
            generation != service.callGeneration)) {
      return false;
    }

    final valid = await service.isCurrentUser();

    return valid &&
        _canNavigate &&
        owner == service.owner &&
        (generation == null ||
            generation == service.callGeneration);
  }

  // ==========================================================
  // CHECK PENDING OVERLAY ACTION
  // FIX: REMOVED OLD expires_at VALIDATION
  // ==========================================================

  Future<void> _checkPendingAction() async {
    if (_busy || !_canNavigate) return;

    final context = _navigatorKey?.currentContext;

    if (context == null || !context.mounted) return;

    _busy = true;

    try {
      final action = await readCallerJson(
        CallerStorageKeys.pendingAction,
      );

      if (action != null) {

        debugPrint(
          '[CALLER NAV] Pending action received',
        );

        final owner =
            action['owner']?.toString() ?? '';

        final generation = action['generation'];

        // ====================================================
        // IMPORTANT FIX:
        // No expiry validation.
        // Validate user and call session instead.
        // ====================================================

        if (generation is! int ||
            owner != service.owner ||
            generation != service.callGeneration ||
            action['session_id'] != '$owner:$generation' ||
            action['phase'] != 'ended') {

          debugPrint(
            '[CALLER NAV] Invalid pending session',
          );

          await _prefs.remove(
            CallerStorageKeys.pendingAction,
          );

          return;
        }

        if (!await _validSession(
          owner,
          generation: generation,
        )) {
          return;
        }

        debugPrint(
          '[CALLER NAV] Pending action accepted',
        );

        // Consume the action only once.

        await _prefs.remove(
          CallerStorageKeys.pendingAction,
        );

        await service.dismissOverlay();

        if (!await _validSession(
          owner,
          generation: generation,
        )) {
          return;
        }

        await _handleAction(
          mobile:
              action['mobile']?.toString() ?? '',

          direction:
              action['direction']?.toString() ??
                  'unknown',

          previousStatus:
              action['status']?.toString() ?? '',

          selectedAction:
              action['action']?.toString() ?? '',

          owner: owner,

          generation: generation,

          expectedDealerId:
              action['dealer_id']?.toString() ?? '',
        );

        return;
      }

      if (!context.mounted) return;

      await _showInAppFallback(context);

    } catch (error, stackTrace) {

      debugPrint(
        '[CALLER NAV] Error: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      _showMessage(
        'Unable to open dealer information. Please retry.',
      );

    } finally {
      _busy = false;
    }
  }

  // ==========================================================
  // HANDLE SELECTED ACTION
  // ==========================================================

  Future<void> _handleAction({
    required String mobile,
    required String direction,
    required String previousStatus,
    required String selectedAction,
    required String owner,
    required int generation,
    required String expectedDealerId,
  }) async {

    if (!await _validSession(
      owner,
      generation: generation,
    )) {
      return;
    }

    final normalizedMobile =
        normalizeDealerMobile(mobile);

    final registered =
        previousStatus ==
            DealerCallerStatus.registered.name;

    final unregistered =
        previousStatus ==
            DealerCallerStatus.unregistered.name;

    final lookupFailed =
        previousStatus ==
            DealerCallerStatus.lookupFailed.name;

    final numberUnavailable =
        previousStatus ==
            DealerCallerStatus.numberUnavailable.name;

    final multipleMatches =
        previousStatus ==
            DealerCallerStatus.multipleMatches.name;

    debugPrint(
      '[CALLER NAV] Status: $previousStatus',
    );

    debugPrint(
      '[CALLER NAV] Action: $selectedAction',
    );

    // ========================================================
    // NUMBER UNAVAILABLE
    // ========================================================

    if (numberUnavailable ||
        normalizedMobile.isEmpty) {

      if (selectedAction == 'dealer_registration' &&
          !registered &&
          !multipleMatches &&
          !lookupFailed) {

        _openDealerRegistration(
          mobile: '',
          verificationRequired: true,
        );

      } else {

        _showMessage(
          'Caller mobile number is unavailable.',
        );
      }

      return;
    }

    // ========================================================
    // GET LOCATION FOR REGISTERED DEALER
    // ========================================================

    String latitude = '';
    String longitude = '';

    if (registered) {

      debugPrint(
        '[CALLER NAV] Getting current GPS location',
      );

      final position =
          await LocationUtil.instance
              .getCurrentLocation()
              .timeout(
                const Duration(seconds: 15),
                onTimeout: () => null,
              );

      if (!await _validSession(
        owner,
        generation: generation,
      )) {
        return;
      }

      if (position == null) {

        debugPrint(
          '[CALLER NAV] GPS unavailable',
        );

        _showMessage(
          'Enable GPS to open Dealer Visit.',
        );

        return;
      }

      latitude = position.latitude.toString();

      longitude = position.longitude.toString();
    }

    // ========================================================
    // REVERIFY DEALER DATABASE
    // ========================================================

    debugPrint(
      '[CALLER NAV] Rechecking Dealer List API',
    );

    final result = await service.lookup.searchDealer(
      mobile: normalizedMobile,

      direction: direction,

      latitude: latitude,

      longitude: longitude,
    );

    if (!await _validSession(
      owner,
      generation: generation,
    )) {
      return;
    }

    final caller = result.caller;

    debugPrint(
      '[CALLER NAV] Verified status: '
      '${caller.status.name}',
    );

    // ========================================================
    // PREVENT INCORRECT DEALER REGISTRATION
    // ========================================================

    if (registered &&
        (!caller.isRegistered ||
            result.dealer == null)) {

      _showMessage(
        'Selected dealer could not be reverified. '
        'Please check the Dealer List before retrying.',
      );

      return;
    }

    // ========================================================
    // RETRY LOOKUP
    // ========================================================

    if (multipleMatches ||
        lookupFailed ||
        selectedAction == 'retry_lookup') {

      await service.publishCaller(caller);

      return;
    }

    if (caller.status ==
        DealerCallerStatus.multipleMatches) {

      await service.publishCaller(caller);

      return;
    }

    // Caller was initially unregistered but
    // is now found in the database.

    if (!registered && caller.isRegistered) {

      await service.publishCaller(caller);

      return;
    }

    // ========================================================
    // REGISTERED DEALER
    // OPEN DEALER VISIT DIRECTLY
    // ========================================================

    if (registered &&
        caller.isRegistered &&
        result.dealer != null) {

      final dealer = result.dealer!;

      final dealerLatitude =
          double.tryParse(
        dealer.latitude ?? '',
      );

      final dealerLongitude =
          double.tryParse(
        dealer.longitude ?? '',
      );

      final outletDistance =
          double.tryParse(
        dealer.outletDistance ?? '',
      );

      final definedRadius =
          double.tryParse(
        dealer.definedRadius ?? '',
      );

      // ======================================================
      // EXISTING DEALER LOCATION VALIDATION
      // ======================================================

      final hasLocation =
          dealerLatitude != null &&
          dealerLongitude != null &&
          dealerLatitude.isFinite &&
          dealerLongitude.isFinite &&
          dealerLatitude.abs() <= 90 &&
          dealerLongitude.abs() <= 180 &&
          !(dealerLatitude == 0 &&
              dealerLongitude == 0);

      if (!hasLocation) {

        debugPrint(
          '[CALLER NAV] Dealer location unavailable',
        );

        _showMessage(
          'Dealer location is unavailable. '
          'Please update the dealer location first.',
        );

        return;
      }

      // ======================================================
      // EXISTING DISTANCE / RADIUS VALIDATION
      // ======================================================

      final withinRadius =
          outletDistance != null &&
          definedRadius != null &&
          outletDistance.isFinite &&
          definedRadius.isFinite &&
          outletDistance >= 0 &&
          definedRadius > 0 &&
          outletDistance < definedRadius;

      if (!withinRadius) {

        debugPrint(
          '[CALLER NAV] Distance validation failed',
        );

        debugPrint(
          '[CALLER NAV] Distance: $outletDistance',
        );

        debugPrint(
          '[CALLER NAV] Radius: $definedRadius',
        );

        _showMessage(
          'You are outside the permitted '
          'dealer visit location.',
        );

        return;
      }

      // ======================================================
      // VALIDATE DEALER ID
      // ======================================================

      final dealerId =
          dealer.outletId.toString().trim();

      final dealerName =
          dealer.outletName.toString();

      if (dealerId.isEmpty ||
          dealerId == '0' ||
          dealerId == 'null') {

        _showMessage(
          'Dealer ID is unavailable.',
        );

        return;
      }

      // Verify the same dealer displayed in the caller card.

      if (expectedDealerId.isNotEmpty &&
          expectedDealerId != dealerId) {

        _showMessage(
          'Dealer record changed. '
          'Open the correct dealer from Dealer List.',
        );

        return;
      }

      if (!await _validSession(
        owner,
        generation: generation,
      )) {
        return;
      }

      // ======================================================
      // DIRECT NAVIGATION TO ADD DEALER VISIT
      // ======================================================

      debugPrint(
        '==========================================',
      );

      debugPrint(
        '[CALLER NAV] Opening Dealer Visit directly',
      );

      debugPrint(
        '[CALLER NAV] Dealer ID: $dealerId',
      );

      debugPrint(
        '[CALLER NAV] Follow-up Type: Phone',
      );

      debugPrint(
        '==========================================',
      );

      _pushNamed(
        'dealrFollowUpAddNew',

        extra: (
          dealerId: dealerId,

          dealerName: dealerName,

          followUpType: 'Phone',
        ),
      );

      return;
    }

    // ========================================================
    // CONFIRMED UNREGISTERED DEALER
    // ========================================================

    if (!registered &&
        caller.isUnregistered &&
        (unregistered ||
            selectedAction == 'dealer_registration')) {

      _openDealerRegistration(
        mobile: normalizedMobile,
      );

      return;
    }

    // Display updated verification information.

    await service.publishCaller(caller);
  }

  // ==========================================================
  // DIRECT DEALER REGISTRATION
  // ==========================================================

  void _openDealerRegistration({
    required String mobile,
    bool verificationRequired = false,
  }) {
    if (!_canNavigate) return;

    final normalizedMobile =
        normalizeDealerMobile(mobile);

    if (verificationRequired) {

      _showMessage(
        'Dealer identity is not verified. '
        'Check for an existing dealer before submitting.',
      );
    }

    debugPrint(
      '[CALLER NAV] Opening Dealer Registration directly',
    );

    _pushNamed(
      'dealrFollowUpAdd',

      extra: normalizedMobile,
    );
  }

  // ==========================================================
  // COMMON GO ROUTER NAVIGATION
  // ==========================================================

  void _pushNamed(
    String name, {
    Object? extra,
  }) {

    if (!_canNavigate) {

      debugPrint(
        '[CALLER NAV] Navigation currently unavailable',
      );

      return;
    }

    final router = _router;

    if (router == null) return;

    try {

      debugPrint(
        '[CALLER NAV] Opening route: $name',
      );

      unawaited(
        router.pushNamed<void>(
          name,

          extra: extra,
        ).then<void>(
          (_) {},

          onError: (
            Object error,
            StackTrace stackTrace,
          ) {

            debugPrint(
              '[CALLER NAV] Route error: $error',
            );

            debugPrintStack(
              stackTrace: stackTrace,
            );

            _showMessage(
              'Unable to open the requested page.',
            );
          },
        ),
      );

    } catch (error, stackTrace) {

      debugPrint(
        '[CALLER NAV] Navigation failed: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      _showMessage(
        'Unable to open Dealer Visit.',
      );
    }
  }

  // ==========================================================
  // IN-APP FALLBACK DIALOG
  // FIX: NO AUTOMATIC EXPIRY
  // ==========================================================

  Future<void> _showInAppFallback(
    BuildContext context,
  ) async {

    if (!_canNavigate ||
        service.overlayTransitioning) {

      return;
    }

    // Use latest persistent overlay payload reader.

    final data = await readCallerCard();

    if (data == null) return;

    // Do not allow navigation during active call
    // or before dealer identification completes.

    if (data['phase'] != 'ended' ||
        data['loading'] == true) {

      return;
    }

    final owner =
        data['owner']?.toString() ?? '';

    final generation = data['generation'];

    if (generation is! int ||
        !await _validSession(
          owner,
          generation: generation,
        )) {

      return;
    }

    final id =
        data['id']?.toString() ?? '';

    // ========================================================
    // PREVENT DUPLICATE FLOATING / IN-APP DIALOG
    // ========================================================

    if (service.overlayTransitioning ||
        await service.isOverlayVisibleFor(id)) {

      return;
    }

    // ========================================================
    // VALIDATE PAYLOAD AGAIN
    // ========================================================

    final current = await readCallerCard();

    if (current == null ||
        current['id'] != id ||
        service.overlayTransitioning ||
        !context.mounted ||
        !await _validSession(
          owner,
          generation: generation,
        )) {

      return;
    }

    if (await service.isOverlayVisibleFor(id) ||
        service.overlayTransitioning) {

      return;
    }

    final rawCaller = current['caller'];

    if (rawCaller is! Map) return;

    final caller = DealerCallerData.fromJson(
      Map<String, dynamic>.from(rawCaller),
    );

    if (!context.mounted) return;

    // ========================================================
    // DISPLAY IN-APP FALLBACK
    // ========================================================

    debugPrint(
      '[CALLER NAV] Showing in-app fallback',
    );

    final confirmed = await showDialog<bool>(
      context: context,

      barrierDismissible: false,

      builder: (dialogContext) {

        return Dialog(
          backgroundColor: Colors.transparent,

          insetPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 24,
          ),

          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 420,
            ),

            child: SingleChildScrollView(
              child: CompactDealerCallerCard(
                caller: caller,

                phase: 'ended',

                direction: caller.direction,

                onClose: () {

                  Navigator.of(dialogContext)
                      .pop(false);
                },

                onProceed: () {

                  Navigator.of(dialogContext)
                      .pop(true);
                },
              ),
            ),
          ),
        );
      },
    );

    if (!await _validSession(
      owner,
      generation: generation,
    )) {

      return;
    }

    // Close only after employee action.

    await service.dismissOverlay();

    if (confirmed != true) return;

    if (!await _validSession(
      owner,
      generation: generation,
    )) {

      return;
    }

    // ========================================================
    // OPEN EXISTING DEALER PAGE
    // ========================================================

    await _handleAction(
      mobile: caller.mobile,

      direction: caller.direction,

      previousStatus: caller.status.name,

      selectedAction: callerAction(caller),

      owner: owner,

      generation: generation,

      expectedDealerId: caller.dealerId,
    );
  }

  // ==========================================================
  // SHOW MESSAGE
  // ==========================================================

  void _showMessage(String message) {

    final context =
        _navigatorKey?.currentContext;

    if (context == null || !context.mounted) {
      return;
    }

    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(
      SnackBar(
        content: Text(message),

        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ==========================================================
  // STOP ON LOGOUT
  // ==========================================================

  void stop() {

    _timer?.cancel();

    _timer = null;

    _router = null;

    _navigatorKey = null;

    debugPrint(
      '[CALLER NAV] Listener stopped',
    );
  }
}