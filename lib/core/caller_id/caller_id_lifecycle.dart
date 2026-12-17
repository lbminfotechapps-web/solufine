import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import 'caller_id_service.dart';
import 'caller_id_navigation.dart';

class CallerIdLifecycle {
  CallerIdLifecycle._();

  static final _sl = GetIt.instance;

  // ==========================================================
  // START AFTER LOGIN / SESSION RESTORE
  // ==========================================================

  static Future<void> start({
    required GoRouter router,
  }) async {
    if (!CallerIdService.isAndroid) return;

    try {
      debugPrint('[CALLER LIFECYCLE] Starting');

      if (!_sl.isRegistered<CallerIdService>() ||
          !_sl.isRegistered<CallerIdNavigation>()) {

        debugPrint(
          '[CALLER LIFECYCLE] DI registration missing',
        );

        return;
      }

      final service = _sl<CallerIdService>();

      final navigation = _sl<CallerIdNavigation>();

      // Avoid duplicate navigation timers.

      navigation.stop();

      navigation.start(
        router: router,
        navigatorKey: router.routerDelegate.navigatorKey,
      );

      debugPrint(
        '[CALLER LIFECYCLE] Navigation started',
      );

      await service.initialize();

      debugPrint(
        '[CALLER LIFECYCLE] Enabled: ${service.enabled}',
      );

      debugPrint(
        '[CALLER LIFECYCLE] Role: '
        '${service.isScreeningRoleGranted}',
      );

    } catch (error, stackTrace) {
      debugPrint(
        '[CALLER LIFECYCLE] Error: ${error.runtimeType}',
      );

      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // ==========================================================
  // STOP ON LOGOUT
  // ==========================================================

  static Future<void> stop() async {
    if (!CallerIdService.isAndroid) return;

    if (_sl.isRegistered<CallerIdNavigation>()) {
      _sl<CallerIdNavigation>().stop();
    }

    if (_sl.isRegistered<CallerIdService>()) {
      await _sl<CallerIdService>().disable();
    }

    debugPrint('[CALLER LIFECYCLE] Stopped');
  }
}