import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:solufine/core/secure_storage/secure_storage.dart';

import 'caller_native_bridge.dart';
import 'caller_overlay_host.dart';
import 'caller_screening_callback.dart';
import 'dealer_caller_data.dart';
import 'dealer_caller_lookup.dart';

class CallerIdService with WidgetsBindingObserver {
  final DealerCallerLookup lookup;

  CallerIdService({
    required this.lookup,
  });

  // ==========================================================
  // SERVICES
  // ==========================================================

  final SharedPreferencesAsync _prefs =
      SharedPreferencesAsync();

  final CallerOverlayHost _overlayHost =
      CallerOverlayHost();

  // Used only for checking the caller ID role.
  // Number events come from the native service.

  final CallerScreeningListener _screening =
      CallerScreeningListener();

  StreamSubscription<CallerNativeEvent>? _subscription;

  Future<void> _queue = Future<void>.value();

  // ==========================================================
  // VARIABLES
  // ==========================================================

  bool _enabled = false;
  bool _starting = false;
  bool _stopping = false;
  bool _callActive = false;
  bool _sessionOpen = false;
  bool _numberConflict = false;
  bool _observerRegistered = false;
  bool _resumeHandling = false;
  bool _loading = false;

  String _mobile = '';
  String _direction = 'unknown';
  String _phase = 'ended';

  String _owner = '';
  String _userId = '';

  String _lookupKey = '';

  String? _visibleOverlayId;

  DateTime? _sessionStartedAt;

  int _callGeneration = 0;
  int _lifecycleGeneration = 0;
  int _lookupRevision = 0;
  int _overlayOperations = 0;

  DealerCallerData? _caller;

  CallerNativeEvent? _pendingScreenedCall;

  static const _screeningTimeout =
      Duration(seconds: 15);

  static const _dealerCallTimeout =
      Duration(seconds: 60);

  // ==========================================================
  // SELECTED DEALER FROM EXISTING DEALER LIST
  // ==========================================================

  ({
    Object token,
    DealerCallerData caller,
    DateTime createdAt,
    String owner,
  })? _pendingDialedDealer;

  DealerCallerData? _activeDialedDealer;

  // ==========================================================
  // GETTERS
  // ==========================================================

  static bool get isAndroid =>
      CallerNativeBridge.isAndroid;

  bool get enabled => _enabled;

  bool get callActive => _callActive;

  String get owner => _owner;

  int get callGeneration => _callGeneration;

  bool get listenerRunning =>
      _subscription != null;

  bool get overlayTransitioning =>
      _overlayOperations > 0;

  bool get isScreeningRoleGranted =>
      _screening.isRoleGranted;

  String get _sessionId =>
      '$_owner:$_callGeneration';

  Future<bool> isOverlayVisibleFor(
    String id,
  ) async {
    return id.isNotEmpty &&
        _visibleOverlayId == id &&
        await _overlayHost.isRunning();
  }

  // ==========================================================
  // PREPARE DEALER CALL FROM DEALER LIST
  // ==========================================================

  Future<Object?> prepareDealerCall(
    DealerCallerData caller,
  ) async {
    if (!isAndroid ||
        !_enabled ||
        !listenerRunning ||
        _callActive ||
        _starting ||
        _stopping) {
      return null;
    }

    final sessionOwner = _owner;
    final generation = _callGeneration;

    if (!await isCurrentUser() ||
        !_enabled ||
        _callActive ||
        _stopping ||
        sessionOwner != _owner ||
        generation != _callGeneration) {

      return null;
    }

    final id = caller.dealerId.trim();

    final mobile =
        normalizeDealerMobile(caller.mobile);

    if (!caller.isRegistered ||
        id.isEmpty ||
        id == '0' ||
        id == 'null' ||
        mobile.isEmpty) {

      return null;
    }

    final token = Object();

    _pendingDialedDealer = (
      token: token,
      caller: caller,
      createdAt: DateTime.now(),
      owner: sessionOwner,
    );

    debugPrint(
      '[DEALER CALL] Selected dealer saved',
    );

    return token;
  }

  void cancelPreparedDealerCall(Object? token) {
    if (token != null &&
        identical(
          _pendingDialedDealer?.token,
          token,
        )) {

      _pendingDialedDealer = null;

      debugPrint(
        '[DEALER CALL] Selected dealer cleared',
      );
    }
  }

  // ==========================================================
  // SERIALIZE CALL EVENTS
  // ==========================================================

  Future<void> _enqueue(
    Future<void> Function() task,
  ) {
    _queue = _queue.then((_) async {
      try {
        await task();

      } catch (error, stackTrace) {

        debugPrint(
          '[CALLER ID] Queue error: $error',
        );

        debugPrintStack(
          stackTrace: stackTrace,
        );
      }
    });

    return _queue;
  }

  // ==========================================================
  // APPLICATION LIFECYCLE
  // ==========================================================

  void _registerLifecycleObserver() {
    if (_observerRegistered || !isAndroid) return;

    WidgetsBinding.instance.addObserver(this);

    _observerRegistered = true;
  }

  void _removeLifecycleObserver() {
    if (!_observerRegistered) return;

    WidgetsBinding.instance.removeObserver(this);

    _observerRegistered = false;
  }

  @override
  void didChangeAppLifecycleState(
    AppLifecycleState state,
  ) {
    if (!isAndroid) return;

    debugPrint(
      '[CALLER ID] App lifecycle: $state',
    );

    if (state == AppLifecycleState.resumed) {

      unawaited(_handleAppResumed());
    }

    // Do not stop monitoring when application is minimized
    // or removed from Recent Apps.
  }

  Future<void> _handleAppResumed() async {
    if (_resumeHandling || _starting || _stopping) {
      return;
    }

    _resumeHandling = true;

    try {
      if (!_enabled || _subscription == null) {

        await initialize();
      }

      if (!_enabled || _stopping) return;

      if (!await isCurrentUser()) {

        await disable();

        return;
      }

      await _enqueue(() async {

        if (!_enabled || _stopping) return;

        if (!await CallerNativeBridge.isRunning()) {

          _callGeneration++;

          _resetCallSession();

          await _clearDisplayed();

          if (!_enabled || _stopping) return;

          await CallerNativeBridge.start();
        }

        if (!_enabled || _stopping) return;

        await _overlayHost.ensureRunning();

        if (_sessionOpen) {

          await _renderCurrent();
        }
      });

      // Clear unused dealer selection after dialer cancellation.

      final token = _pendingDialedDealer?.token;

      if (token != null && !_callActive) {

        unawaited(
          Future<void>.delayed(
            const Duration(seconds: 2),
          ).then<void>((_) {

            if (!_callActive &&
                WidgetsBinding.instance.lifecycleState ==
                    AppLifecycleState.resumed) {

              cancelPreparedDealerCall(token);
            }
          }),
        );
      }

    } catch (error, stackTrace) {

      debugPrint(
        '[CALLER ID] Resume error: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

    } finally {

      _resumeHandling = false;
    }
  }

  // ==========================================================
  // PERMISSIONS
  // ==========================================================

  // Android may deliver a permission result before the activity resumes.
  Future<bool> _waitForForeground() async {
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      return true;
    }
    final resumed = Completer<void>();
    final listener = AppLifecycleListener(onResume: () {
      if (!resumed.isCompleted) resumed.complete();
    });
    try {
      await resumed.future.timeout(const Duration(seconds: 15));
      return true;
    } on TimeoutException {
      debugPrint('[CALLER ID] Waiting for foreground timed out');
      return false;
    } finally {
      listener.dispose();
    }
  }

  Future<bool> requestPermissions() async {
    if (!isAndroid || !await _waitForForeground()) return false;
    try {
      for (final permission in [
        Permission.phone,
        Permission.contacts,
        Permission.notification,
      ]) {
        if (await permission.isGranted) continue;
        final status = await permission.request();
        if (!await _waitForForeground()) return false;
        if (permission == Permission.phone && !status.isGranted) {
          debugPrint('[CALLER ID] Phone permission denied');
          return false;
        }
      }
      if (!await FlutterOverlayWindow.isPermissionGranted()) {
        await FlutterOverlayWindow.requestPermission();
        if (!await _waitForForeground()) return false;
      }
      final granted = await FlutterOverlayWindow.isPermissionGranted();
      debugPrint('[CALLER ID] Overlay permission granted: $granted');
      return granted;
    } catch (error) {
      debugPrint('[CALLER ID] Permission error: $error');
      return false;
    }
  }
  // ==========================================================
  // ENABLE CALLER ID
  // ==========================================================

  Future<bool> enable() async {
    if (!isAndroid || _stopping) return false;

    if (!await requestPermissions()) {

      return false;
    }

    final userData =
        await SecureStorage.instance.getUserData();

    final userId =
        userData?['user_id']?.toString() ?? '';

    if (userId.isEmpty) return false;

    await _prefs.setBool(
      CallerStorageKeys.enabled,
      true,
    );

    _registerLifecycleObserver();

    final enabled = await _prefs.getBool(CallerStorageKeys.enabled);
    if (_stopping || enabled != true) return false;
    return _start();
  }

  // ==========================================================
  // INITIALIZE AFTER LOGIN
  // ==========================================================

  Future<void> initialize() async {
    if (!isAndroid || _stopping) return;

    try {
      final savedEnabled =
          await _prefs.getBool(
            CallerStorageKeys.enabled,
          ) ??
          false;

      if (!savedEnabled) return;

      _registerLifecycleObserver();

      if (!await Permission.phone.isGranted) {
        return;
      }

      await _start();

    } catch (error) {

      debugPrint(
        '[CALLER ID] Initialization error: $error',
      );
    }
  }

  // ==========================================================
  // START NATIVE MONITORING
  // ==========================================================

  // Setup and the resume observer may both start monitoring after permission
  // settings close. Both callers must receive the same startup result.
  Future<bool>? _startFuture;

  Future<bool> _start() {
    return _startFuture ??= _startMonitoring().whenComplete(() {
      _startFuture = null;
    });
  }

  Future<bool> _startMonitoring() async {
    if (!isAndroid || _starting || _stopping) {
      return false;
    }

    if (_enabled && _subscription != null) {
      return isCurrentUser();
    }

    if (WidgetsBinding.instance.lifecycleState !=
        AppLifecycleState.resumed) {

      return false;
    }

    _starting = true;

    final lifecycle = ++_lifecycleGeneration;

    bool validLifecycle() {
      return lifecycle == _lifecycleGeneration &&
          !_stopping;
    }

    try {
      final userData =
          await SecureStorage.instance.getUserData();

      final userId =
          userData?['user_id']?.toString() ?? '';

      if (userId.isEmpty ||
          !await Permission.phone.isGranted ||
          !validLifecycle()) {

        return false;
      }

      _userId = userId;

      _owner =
          '$userId:${DateTime.now().microsecondsSinceEpoch}';

      _callGeneration++;

      _resetCallSession();

      await _clearDisplayed();

      await _prefs.remove(
        callerClosedSessionKey,
      );

      await _prefs.remove(
        CallerStorageKeys.pendingCall,
      );

      await _prefs.remove(
        CallerStorageKeys.pendingAction,
      );

      if (!validLifecycle()) return false;

      await _prefs.setString(
        CallerStorageKeys.owner,
        _owner,
      );

      await _prefs.setBool(
        CallerStorageKeys.enabled,
        true,
      );

      if (!validLifecycle()) {

        throw StateError(
          'Caller ID start cancelled',
        );
      }

      _enabled = true;

      // ======================================================
      // NATIVE EVENT LISTENER
      // ======================================================

      _subscription =
          CallerNativeBridge.stream.listen(

        (event) {

          if (!_enabled || !validLifecycle()) {
            return;
          }

          unawaited(
            _enqueue(() async {

              if (!_enabled ||
                  !validLifecycle()) {
                return;
              }

              await _handleNativeEvent(event);
            }),
          );
        },

        onError: (
          Object error,
          StackTrace stackTrace,
        ) {

          debugPrint(
            '[CALLER ID] Native event error: $error',
          );

          debugPrintStack(
            stackTrace: stackTrace,
          );
        },

        onDone: () {

          if (!validLifecycle()) return;

          _subscription = null;

          unawaited(
            _enqueue(() async {

              if (!validLifecycle()) return;

              _callGeneration++;

              _resetCallSession();

              await _clearDisplayed();
            }),
          );
        },
      );

      // Prepare foreground overlay before leaving the app.

      final overlayReady =
          await _overlayHost.ensureRunning();

      if (!overlayReady ||
          !validLifecycle()) {

        throw StateError(
          'Unable to prepare caller overlay',
        );
      }

      final monitoringReady =
          await CallerNativeBridge.start();

      if (!monitoringReady ||
          !validLifecycle()) {

        throw StateError(
          'Unable to start native caller monitoring',
        );
      }

      debugPrint(
        '[CALLER ID] Overlay ready: $overlayReady',
      );

      debugPrint(
        '[CALLER ID] Native monitoring: $monitoringReady',
      );

      debugPrint(
        '[CALLER ID] Screening role: '
        '$isScreeningRoleGranted',
      );

      if (!isScreeningRoleGranted) {

        debugPrint(
          '[CALLER ID] Select Solufine as Caller ID & spam app',
        );
      }

      return true;

    } catch (error, stackTrace) {

      debugPrint(
        '[CALLER ID] Start error: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      _enabled = false;

      await _subscription?.cancel();

      _subscription = null;

      await CallerNativeBridge.stop();

      await _clearDisplayed();

      await _overlayHost.stop();

      await _prefs.remove(
        CallerStorageKeys.owner,
      );

      if (!validLifecycle()) {

        await _prefs.setBool(
          CallerStorageKeys.enabled,
          false,
        );
      }

      _resetCallSession();

      _owner = '';
      _userId = '';

      return false;

    } finally {

      _starting = false;
    }
  }

  // ==========================================================
  // CHECK LOGGED-IN EMPLOYEE
  // ==========================================================

  Future<bool> isCurrentUser() async {
    if (!_enabled || _userId.isEmpty) {
      return false;
    }

    final expectedUser = _userId;

    final data =
        await SecureStorage.instance.getUserData();

    return _enabled &&
        _userId == expectedUser &&
        data?['user_id']?.toString() ==
            expectedUser;
  }

  // ==========================================================
  // OPEN CALLER ID SETTINGS
  // ==========================================================

  Future<void> openCallerIdSettings() async {
    if (!isAndroid) return;

    if (isScreeningRoleGranted || _screening.requestRole()) return;

    // Fall back to default apps when Android cannot launch the role prompt.

    const intent = AndroidIntent(
      action:
          'android.settings.MANAGE_DEFAULT_APPS_SETTINGS',
    );

    await intent.launch();
  }

  // ==========================================================
  // HANDLE NATIVE EVENTS
  // ==========================================================

  Future<void> _handleNativeEvent(
    CallerNativeEvent event,
  ) async {
    if (!_enabled || _stopping) return;

    if (!await isCurrentUser()) {

      unawaited(disable());

      return;
    }

    // ========================================================
    // ACTUAL MOBILE NUMBER RECEIVED
    // ========================================================

    if (event.type == 'screened') {

      await _handleScreenedCaller(event);

      return;
    }

    if (event.type != 'state') return;

    switch (event.status) {

      // ======================================================
      // INCOMING CALL
      // ======================================================

      case 'CALL_INCOMING':

        debugPrint(
          '[PHONE STATE] INCOMING CALL',
        );

        // Never assign previous outgoing dealer
        // to an incoming call.

        _pendingDialedDealer = null;
        _activeDialedDealer = null;

        if (!_callActive) {

          await _startCallSession(
            event.capturedAt,
            direction: 'incoming',
            phase: 'ringing',
          );

        } else if (_phase != 'ringing') {

          // Possible simultaneous call or call waiting.

          _numberConflict = true;

          _mobile = '';
        }

        // Display and check Dealer List immediately.

        await _refreshIdentification();

        break;

      // ======================================================
      // OUTGOING / ANSWERED CALL
      // ======================================================

      case 'CALL_STARTED':

        debugPrint(
          '[PHONE STATE] CALL STARTED',
        );

        if (!_callActive) {

          await _startCallSession(
            event.capturedAt,
            direction: 'unknown',
            phase: 'active',
          );

        } else {

          _phase = 'active';
        }

        // Display without waiting for disconnect.

        await _refreshIdentification();

        break;

      // ======================================================
      // CALL ENDED
      // ======================================================

      case 'CALL_ENDED':

        if (!_callActive) return;

        debugPrint(
          '[PHONE STATE] CALL ENDED',
        );

        _callActive = false;

        _phase = 'ended';

        _pendingDialedDealer = null;

        _pendingScreenedCall = null;

        await _prefs.remove(
          CallerStorageKeys.pendingCall,
        );

        // Do not hide the card.
        // Enable Dealer Visit / Registration.

        await _refreshIdentification();

        break;

      default:
        break;
    }
  }

  // ==========================================================
  // START CALL SESSION
  // ==========================================================

  Future<void> _startCallSession(
    DateTime capturedAt, {
    required String direction,
    required String phase,
  }) async {
    final prepared = _pendingDialedDealer;

    final screened = _pendingScreenedCall;

    _callGeneration++;
    _lookupRevision++;

    _sessionOpen = true;
    _callActive = true;
    _numberConflict = false;
    _loading = false;

    _mobile = '';

    _direction = direction;

    _phase = phase;

    _sessionStartedAt = capturedAt;

    _caller = null;

    _lookupKey = '';

    _activeDialedDealer = null;

    _pendingDialedDealer = null;

    _pendingScreenedCall = null;

    // ========================================================
    // IMPORTANT INCOMING CALL FIX
    //
    // Screening number may arrive BEFORE ringing state.
    // Recover that number for the current call.
    // ========================================================

    if (screened != null) {

      final elapsed = capturedAt.difference(
        screened.capturedAt,
      );

      final compatibleDirection =
          direction == 'unknown' ||
          direction == screened.direction;

      if (!elapsed.isNegative &&
          elapsed <= _screeningTimeout &&
          compatibleDirection) {

        _acceptScreenedNumber(screened);

        debugPrint(
          '[SCREENING] Pending mobile attached to call',
        );

      } else {

        debugPrint(
          '[SCREENING] Previous number ignored',
        );
      }
    }

    // ========================================================
    // SELECTED DEALER FROM EXISTING DEALER LIST
    // OUTGOING CALL FALLBACK
    // ========================================================

    if (prepared != null &&
        _direction != 'incoming' &&
        prepared.owner == _owner &&
        !_numberConflict) {

      final elapsed = capturedAt.difference(
        prepared.createdAt,
      );

      final selectedMobile =
          normalizeDealerMobile(
        prepared.caller.mobile,
      );

      if (!elapsed.isNegative &&
          elapsed <= _dealerCallTimeout &&
          selectedMobile.isNotEmpty &&
          (_mobile.isEmpty ||
              _mobile == selectedMobile)) {

        _activeDialedDealer = prepared.caller;

        debugPrint(
          '[CALLER ID] Prepared dealer attached',
        );
      }
    }

    // Remove previous call's card, not the foreground service.

    await _clearDisplayed();

    await _prefs.remove(
      CallerStorageKeys.pendingAction,
    );

    debugPrint(
      '[CALLER ID] Session: $_callGeneration',
    );

    debugPrint(
      '[CALLER ID] Direction: $_direction',
    );

    debugPrint(
      '[CALLER ID] Mobile available: '
      '${_mobile.isNotEmpty}',
    );
  }

  // ==========================================================
  // IMPORTANT: HANDLE INCOMING CALLER MOBILE
  // ==========================================================

  Future<void> _handleScreenedCaller(
    CallerNativeEvent event,
  ) async {
    if (!_enabled || _stopping) return;

    final number =
        normalizeDealerMobile(event.number);

    debugPrint(
      '[SCREENING] Event received',
    );

    debugPrint(
      '[SCREENING] Direction: ${event.direction}',
    );

    debugPrint(
      '[SCREENING] Valid mobile: '
      '${number.isNotEmpty}',
    );

    if (number.isEmpty) {

      debugPrint(
        '[SCREENING] Mobile number unavailable or invalid',
      );

      return;
    }

    if (event.direction != 'incoming' &&
        event.direction != 'outgoing') {

      return;
    }

    // ========================================================
    // NUMBER ARRIVED BEFORE PHONE RINGING
    // ========================================================

    if (!_callActive) {

      _pendingScreenedCall = event;

      debugPrint(
        '[SCREENING] Mobile saved for next call state',
      );

      return;
    }

    // ========================================================
    // NUMBER ARRIVED AFTER PHONE STARTED RINGING
    // ========================================================

    final startedAt = _sessionStartedAt;

    if (startedAt == null) return;

    final difference = event.capturedAt
        .difference(startedAt)
        .abs();

    if (difference > _screeningTimeout) {

      // Conflicting details could represent another call.

      if (_mobile.isNotEmpty &&
          number != _mobile) {

        _numberConflict = true;

        _mobile = '';

        _activeDialedDealer = null;

        await _refreshIdentification();
      }

      debugPrint(
        '[SCREENING] Event outside matching window',
      );

      return;
    }

    _acceptScreenedNumber(event);

    debugPrint(
      '[SCREENING] Mobile accepted: '
      '${_mobile.isNotEmpty}',
    );

    // MOST IMPORTANT:
    // Once the mobile arrives, check Dealer List again.

    await _refreshIdentification();
  }

  // ==========================================================
  // NORMALIZE AND ACCEPT CALLER NUMBER
  // ==========================================================

  void _acceptScreenedNumber(
    CallerNativeEvent event,
  ) {
    if (_numberConflict) return;

    final number =
        normalizeDealerMobile(event.number);

    if (number.isEmpty) return;

    final direction = event.direction;

    if (direction != 'incoming' &&
        direction != 'outgoing') {

      return;
    }

    if (_direction != 'unknown' &&
        _direction != direction) {

      _numberConflict = true;

      _mobile = '';

      _activeDialedDealer = null;

      return;
    }

    _direction = direction;

    if (_direction == 'incoming') {

      _activeDialedDealer = null;
    }

    if (_mobile.isNotEmpty &&
        _mobile != number) {

      _numberConflict = true;

      _mobile = '';

      _activeDialedDealer = null;

      return;
    }

    _mobile = number;

    final selected = _activeDialedDealer;

    if (selected != null &&
        normalizeDealerMobile(selected.mobile) != number) {

      _activeDialedDealer = null;
    }

    debugPrint(
      '[CALLER ID] Valid mobile captured',
    );
  }

  // ==========================================================
  // CHECK DEALER LIST DURING CALL
  // ==========================================================

  Future<void> _refreshIdentification() async {
    if (!_enabled || !_sessionOpen || _stopping) {
      return;
    }

    final closed = await _prefs.getString(
      callerClosedSessionKey,
    );

    if (closed == _sessionId) {

      debugPrint(
        '[CALLER ID] Current card already closed',
      );

      return;
    }

    final selected = _activeDialedDealer;

    final mobile =
        normalizeDealerMobile(_mobile);

    final String key;

    if (_numberConflict) {

      key = 'conflict';

    } else if (mobile.isNotEmpty) {

      key = 'number:$mobile:$_direction';

    } else if (selected != null) {

      key = 'selected:${selected.dealerId}';

    } else {

      key = 'unavailable:$_direction';
    }

    // Avoid repeating API on answer/disconnect
    // when caller identity has not changed.

    if (_lookupKey != key) {

      _lookupKey = key;

      final revision = ++_lookupRevision;

      _loading = false;

      if (_numberConflict) {

        _caller = DealerCallerData(
          status:
              DealerCallerStatus.numberUnavailable,

          mobile: '',

          direction: _direction,

          message:
              'Conflicting call details detected.',
        );

      } else if (mobile.isNotEmpty) {

        // ====================================================
        // ACTUAL MOBILE RECEIVED
        // CALL EXISTING DEALER LIST API
        // ====================================================

        _loading = true;

        _caller = DealerCallerData(
          status:
              DealerCallerStatus.lookupFailed,

          mobile: mobile,

          direction: _direction,

          message: 'Checking Dealer List...',
        );

        debugPrint(
          '[DEALER LOOKUP] Valid mobile found',
        );

        debugPrint(
          '[DEALER LOOKUP] Direction: $_direction',
        );

        unawaited(
          _lookupDuringCall(
            mobile: mobile,

            direction: _direction,

            sessionOwner: _owner,

            generation: _callGeneration,

            revision: revision,
          ),
        );

      } else if (selected != null) {
        // Android may omit the outgoing number. Verify the selected dealer
        // separately and keep the confirmation prompt for this case.
        _loading = true;
        _caller = selected;
        unawaited(
          _lookupDuringCall(
            mobile: normalizeDealerMobile(selected.mobile),
            direction: 'outgoing',
            sessionOwner: _owner,
            generation: _callGeneration,
            revision: revision,
            selected: selected,
          ),
        );
      } else {

        // Never classify missing number as New Dealer.

        _caller = DealerCallerData(
          status:
              DealerCallerStatus.numberUnavailable,

          mobile: '',

          direction: _direction,

          message: _callActive
              ? 'Waiting for caller mobile number.'
              : 'Android did not supply the caller number.',
        );

        debugPrint(
          '[DEALER LOOKUP] Skipped: mobile unavailable',
        );
      }
    }

    await _renderCurrent();
  }

  // ==========================================================
  // EXISTING DEALER LIST API
  // SAME LOOKUP AS YOUR PREVIOUS IMPLEMENTATION
  // ==========================================================

  Future<void> _lookupDuringCall({
    required String mobile,
    required String direction,
    required String sessionOwner,
    required int generation,
    required int revision,
    DealerCallerData? selected,
  }) async {
    DealerCallerData caller;

    try {

      debugPrint(
        '[DEALER LOOKUP] API started',
      );

      debugPrint(
        '[DEALER LOOKUP] Searching existing Dealer Master',
      );

      // Your previous working Dealer API.

      final result = await lookup.searchDealer(
        mobile: mobile,

        direction: direction,
      );

      caller = result.caller;
      if (selected != null && caller.isRegistered) {
        if (caller.dealerId.trim() != selected.dealerId.trim() ||
            normalizeDealerMobile(caller.mobile) != mobile) {
          caller = DealerCallerData(
            status: DealerCallerStatus.lookupFailed,
            mobile: mobile,
            direction: direction,
          );
        } else {
          caller = selected;
        }
      }

      debugPrint(
        '[DEALER LOOKUP] API result: '
        '${caller.status.name}',
      );

      debugPrint(
        '[DEALER LOOKUP] Registered: '
        '${caller.isRegistered}',
      );

    } catch (error, stackTrace) {

      debugPrint(
        '[DEALER LOOKUP] API error: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      caller = DealerCallerData(
        status:
            DealerCallerStatus.lookupFailed,

        mobile: mobile,

        direction: direction,

        message:
            'Unable to retrieve dealer information.',
      );
    }

    await _enqueue(() async {

      // Ignore stale results if another call has started.

      if (!_enabled ||
          !_sessionOpen ||
          _stopping ||
          _owner != sessionOwner ||
          _callGeneration != generation ||
          _lookupRevision != revision) {

        return;
      }

      if (!await isCurrentUser()) return;

      if (!_enabled ||
          _owner != sessionOwner ||
          _callGeneration != generation ||
          _lookupRevision != revision) {

        return;
      }

      final closed = await _prefs.getString(
        callerClosedSessionKey,
      );

      if (closed == _sessionId) return;

      _caller = caller;

      _loading = false;

      if (caller.isRegistered) {

        debugPrint(
          '[DEALER LOOKUP] Dealer found successfully',
        );

      } else if (caller.isUnregistered) {

        debugPrint(
          '[DEALER LOOKUP] No matching dealer found',
        );

      } else {

        debugPrint(
          '[DEALER LOOKUP] Verification required',
        );
      }

      // Update existing Caller ID card.

      await _renderCurrent();
    });
  }

  // ==========================================================
  // DISPLAY CALLER CARD
  // NO AUTO HIDE TIMER
  // ==========================================================




  // Future<void> _renderCurrent() async {
  //   final caller = _caller;

  //   if (!_enabled ||
  //       !_sessionOpen ||
  //       _stopping ||
  //       caller == null ||
  //       !await isCurrentUser()) {

  //     return;
  //   }

  //   final sessionId = _sessionId;

  //   final closed = await _prefs.getString(
  //     callerClosedSessionKey,
  //   );

  //   if (closed == sessionId ||
  //       !_enabled ||
  //       sessionId != _sessionId) {

  //     return;
  //   }

  //   // DO NOT validate !_callActive here.
  //   // Overlay must display during incoming/outgoing call.

  //   _overlayOperations++;

  //   try {

  //     final id = DateTime.now()
  //         .microsecondsSinceEpoch
  //         .toString();

  //     await _prefs.setString(
  //       CallerStorageKeys.overlayData,

  //       jsonEncode({
  //         'id': id,

  //         'session_id': sessionId,

  //         'owner': _owner,

  //         'generation': _callGeneration,

  //         'phase': _phase,

  //         'direction': _direction,

  //         'loading': _loading,

  //         'caller': caller.toJson(),

  //         // No expires_at.
  //         // No automatic dismiss timer.
  //       }),
  //     );

  //     final valid = await readCallerCard();

  //     if (valid?['id'] != id ||
  //         !_enabled ||
  //         sessionId != _sessionId) {

  //       return;
  //     }

  //     final shown = await _overlayHost.show();

  //     final current = await readCallerCard();

  //     if (current?['id'] != id ||
  //         !_enabled ||
  //         sessionId != _sessionId) {

  //       if (current == null) {

  //         await _overlayHost.hide();
  //       }

  //       return;
  //     }

  //     _visibleOverlayId =
  //         shown ? id : null;

  //     debugPrint(
  //       '[OVERLAY] Phase: $_phase',
  //     );

  //     debugPrint(
  //       '[OVERLAY] Caller status: '
  //       '${caller.status.name}',
  //     );

  //     debugPrint(
  //       '[OVERLAY] Dealer registered: '
  //       '${caller.isRegistered}',
  //     );

  //     debugPrint(
  //       '[OVERLAY] Visible: $shown',
  //     );

  //   } catch (error, stackTrace) {

  //     debugPrint(
  //       '[OVERLAY] Render error: $error',
  //     );

  //     debugPrintStack(
  //       stackTrace: stackTrace,
  //     );

  //   } finally {

  //     _overlayOperations--;
  //   }
  // }


Future<void> _renderCurrent() async {
  final caller = _caller;

  if (!_enabled ||
      !_sessionOpen ||
      _stopping ||
      caller == null ||
      !await isCurrentUser()) {
    return;
  }

  final sessionId = _sessionId;

  final closed = await _prefs.getString(
    callerClosedSessionKey,
  );

  if (closed == sessionId ||
      !_enabled ||
      sessionId != _sessionId) {
    return;
  }

  // ==========================================================
  // DISPLAY ONLY REGISTERED DEALERS
  // ==========================================================

  final mobile = normalizeDealerMobile(caller.mobile);

  if (mobile.isEmpty || _numberConflict || _loading || !caller.isRegistered) {
    await _clearDisplayed();
    return;
  }
  // ==========================================================
  // REGISTERED DEALER FOUND
  // ==========================================================

  debugPrint(
    '[CALLER ID] Registered dealer found',
  );

  debugPrint(
    '[CALLER ID] Dealer ID: ${caller.dealerId}',
  );

  _overlayOperations++;

  try {
    final id = DateTime.now()
        .microsecondsSinceEpoch
        .toString();

    await _prefs.setString(
      CallerStorageKeys.overlayData,

      jsonEncode({
        'id': id,

        'session_id': sessionId,

        'owner': _owner,

        'generation': _callGeneration,

        'phase': _phase,

        'direction': _direction,

        'loading': _loading,

        'caller': caller.toJson(),
      }),
    );

    final valid = await readCallerCard();

    if (valid?['id'] != id ||
        !_enabled ||
        sessionId != _sessionId) {
      return;
    }

    // Display centered Caller ID dialog.

    final shown = await _overlayHost.show();

    final current = await readCallerCard();

    if (current?['id'] != id ||
        !_enabled ||
        sessionId != _sessionId) {

      if (current == null) {
        await _overlayHost.hide();
      }

      return;
    }

    _visibleOverlayId = shown ? id : null;

    debugPrint(
      '[OVERLAY] Phase: $_phase',
    );

    debugPrint(
      '[OVERLAY] Dealer Name: ${caller.dealerName}',
    );

    debugPrint(
      '[OVERLAY] Registered: ${caller.isRegistered}',
    );

    debugPrint(
      '[OVERLAY] Visible: $shown',
    );

  } catch (error, stackTrace) {

    debugPrint(
      '[OVERLAY] Render error: $error',
    );

    debugPrintStack(
      stackTrace: stackTrace,
    );

  } finally {

    _overlayOperations--;
  }
}


  // ==========================================================
  // PUBLISH RETRY / MANUAL TEST RESULT
  // ==========================================================

  Future<void> publishCaller(
    DealerCallerData caller,
  ) async {
    final sessionOwner = _owner;

    final generation = _callGeneration;

    await _enqueue(() async {

      if (!_enabled ||
          _callActive ||
          _stopping ||
          _owner != sessionOwner ||
          _callGeneration != generation ||
          !await isCurrentUser()) {

        return;
      }

      if (!_sessionOpen) {

        _callGeneration++;

        _sessionOpen = true;
      }

      await _prefs.remove(
        callerClosedSessionKey,
      );

      _lookupRevision++;

      _caller = caller;

      _phase = 'ended';

      _direction = caller.direction;

      _loading = false;

      await _renderCurrent();
    });
  }

  // ==========================================================
  // CLEAR PREVIOUS CARD
  // ==========================================================

  Future<void> _clearDisplayed() async {
    _visibleOverlayId = null;

    await _prefs.remove(
      CallerStorageKeys.overlayData,
    );

    await _overlayHost.hide();
  }

  // ==========================================================
  // MANUAL DISMISS
  // ==========================================================

  Future<void> dismissOverlay() async {
    final session = _sessionId;

    await _enqueue(() async {

      if (session != _sessionId) return;

      await _prefs.setString(
        callerClosedSessionKey,
        session,
      );

      await _clearDisplayed();
    });
  }

  // ==========================================================
  // RESET CALL SESSION
  // ==========================================================

  void _resetCallSession() {
    _callActive = false;

    _sessionOpen = false;

    _numberConflict = false;

    _loading = false;

    _mobile = '';

    _direction = 'unknown';

    _phase = 'ended';

    _sessionStartedAt = null;

    _lookupRevision++;

    _lookupKey = '';

    _caller = null;

    _pendingScreenedCall = null;

    _pendingDialedDealer = null;

    _activeDialedDealer = null;
  }

  // ==========================================================
  // CALLER ID CONFIGURATION
  // ==========================================================

  Future<Map<String, bool>>
      checkCallerIdConfiguration() async {
    if (!isAndroid) {
      return <String, bool>{};
    }

    final configuration = <String, bool>{

      'enabled': _enabled,

      'listener': listenerRunning,

      'nativeMonitoring':
          await CallerNativeBridge.isRunning(),

      'phone':
          await Permission.phone.isGranted,

      'contacts':
          await Permission.contacts.isGranted,

      'notification':
          await Permission.notification.isGranted,

      'overlay':
          await FlutterOverlayWindow
              .isPermissionGranted(),

      'overlayActive':
          await _overlayHost.isRunning(),

      'screeningRole':
          isScreeningRoleGranted,

      'currentUser':
          await isCurrentUser(),
    };

    configuration.forEach((key, value) {

      debugPrint(
        '[CALLER CONFIG] $key: $value',
      );
    });

    return configuration;
  }

  // ==========================================================
  // PRINT SERVICE STATUS
  // ==========================================================

  Future<void> printCallerIdStatus() async {

    await checkCallerIdConfiguration();

    debugPrint(
      '[CALLER ID] Call active: $_callActive',
    );

    debugPrint(
      '[CALLER ID] Phase: $_phase',
    );

    debugPrint(
      '[CALLER ID] Mobile available: '
      '${_mobile.isNotEmpty}',
    );

    debugPrint(
      '[CALLER ID] Session open: $_sessionOpen',
    );
  }

  // ==========================================================
  // MANUALLY TEST EXISTING DEALER API
  // ==========================================================

  Future<void> testLookup(String mobile) async {
    if (!await isCurrentUser() || _callActive) {
      return;
    }

    final normalizedMobile =
        normalizeDealerMobile(mobile);

    if (normalizedMobile.isEmpty) {

      debugPrint(
        '[TEST LOOKUP] Invalid mobile number',
      );

      return;
    }

    final generation = _callGeneration;

    final sessionOwner = _owner;

    try {
      debugPrint(
        '[TEST LOOKUP] Dealer API started',
      );

      final result = await lookup.searchDealer(
        mobile: normalizedMobile,

        direction: 'unknown',
      );

      debugPrint(
        '[TEST LOOKUP] Result: '
        '${result.caller.status.name}',
      );

      if (generation != _callGeneration ||
          sessionOwner != _owner ||
          _callActive) {

        return;
      }

      await publishCaller(result.caller);

    } catch (error) {

      debugPrint(
        '[TEST LOOKUP] Error: $error',
      );
    }
  }

  Future<void> testOverlay() async {
    await publishCaller(
      DealerCallerData(
        status:
            DealerCallerStatus.numberUnavailable,

        mobile: '',

        direction: 'unknown',

        message: 'Solufine Caller ID test',
      ),
    );
  }

  Future<void> testDirectOverlay() async {
    await testOverlay();
  }

  // ==========================================================
  // DISABLE ON LOGOUT OR CALLER ID OFF
  // ==========================================================

  Future<void> disable() async {
    if (_stopping) return;

    _stopping = true;

    try {

      // Invalidate session BEFORE stopping native service.

      _enabled = false;

      _callGeneration++;

      _lifecycleGeneration++;

      _removeLifecycleObserver();

      await _prefs.setBool(
        CallerStorageKeys.enabled,
        false,
      );

      await _subscription?.cancel();

      _subscription = null;

      await CallerNativeBridge.stop();

      await _enqueue(() async {

        _resetCallSession();

        await _clearDisplayed();

        await _prefs.remove(
          CallerStorageKeys.pendingCall,
        );

        await _prefs.remove(
          CallerStorageKeys.pendingAction,
        );

        await _prefs.remove(
          CallerStorageKeys.owner,
        );

        await _prefs.remove(
          callerClosedSessionKey,
        );
      });

    } finally {

      await _overlayHost.stop();

      _owner = '';

      _userId = '';

      _stopping = false;

      debugPrint(
        '[CALLER ID] Service disabled',
      );
    }
  }
}