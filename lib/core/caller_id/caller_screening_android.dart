import 'package:flutter/foundation.dart';
import 'package:telephony_kit/telephony_kit.dart';

bool get isSupported =>
    !kIsWeb &&
    defaultTargetPlatform == TargetPlatform.android;

// ==========================================
// CHECK CALL SCREENING ROLE
// ==========================================

bool isRoleGranted() {
  if (!isSupported) return false;

  try {
    final granted =
        TelephonyKit.instance.isCallScreeningRoleHeld;

    debugPrint('[SCREENING] Role granted: $granted');

    return granted;
  } catch (error, stackTrace) {
    debugPrint('[SCREENING] Role check failed: $error');
    debugPrintStack(stackTrace: stackTrace);

    return false;
  }
}

// ==========================================
// REQUEST CALL SCREENING ROLE
// ==========================================

bool requestRole() {
  if (!isSupported) return false;

  try {
    if (isRoleGranted()) return true;

    final requested =
        TelephonyKit.instance.requestCallScreeningRole();

    debugPrint('[SCREENING] Role request: $requested');

    return requested;
  } catch (error) {
    debugPrint('[SCREENING] Role request failed: $error');

    return false;
  }
}

// ==========================================
// LISTEN TO SCREENED CALL NUMBERS
// ==========================================

Stream<String> screenedNumbers() {
  if (!isSupported) {
    return const Stream<String>.empty();
  }

  final telephony = TelephonyKit.instance;

  // Never block or silence calls.
  telephony.screening.enabled = false;

  debugPrint('[SCREENING] Blocking rules disabled');

  debugPrint(
    '[SCREENING] Role held: '
    '${telephony.isCallScreeningRoleHeld}',
  );

  debugPrint('[SCREENING] Creating screenedCalls stream');

  return telephony.screenedCalls.map((call) {
    final number = call.number.trim();

    debugPrint('========== SCREENING EVENT ==========');

    debugPrint(
      '[SCREENING] Incoming callback received',
    );

    debugPrint(
      '[SCREENING] Number available: ${number.isNotEmpty}',
    );

    debugPrint(
      '[SCREENING] Number length: ${number.length}',
    );

    debugPrint('=====================================');

    return number;
  });
}