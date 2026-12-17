import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'caller_id_service.dart';
import 'caller_id_lifecycle.dart';

class CallerIdAutoSetup {
  CallerIdAutoSetup._();

  static bool _initializing = false;

  static Future<void> initialize({
    required BuildContext context,
    required GoRouter router,
  }) async {
    if (!CallerIdService.isAndroid) return;

    if (_initializing) return;

    _initializing = true;

    try {
      final service = GetIt.I<CallerIdService>();

      final prefs = SharedPreferencesAsync();

      // Restore previously enabled Caller ID.
      await CallerIdLifecycle.start(
        router: router,
      );

      // Already configured. No dialog required.
      if (service.enabled &&
          service.isScreeningRoleGranted) {
        debugPrint('[CALLER AUTO] Already configured');
        return;
      }

      final setupShown = await prefs.getBool(
        'solufine_caller_setup_shown',
      ) ?? false;

      if (setupShown || !context.mounted) return;

      // One-time employee consent.
      final accepted = await showDialog<bool>(
        context: context,

        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),

            title: const Column(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Color(0xFFE8F5EE),
                  child: Icon(
                    Icons.phone_in_talk_rounded,
                    size: 32,
                    color: Color(0xFF087E53),
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'Smart Caller ID',
                  textAlign: TextAlign.center,
                ),
              ],
            ),

            content: const Text(
              'Enable automatic dealer identification '
              'after phone calls.\n\n'
              'Solufine requires phone, caller ID '
              'and floating window permissions.',
              textAlign: TextAlign.center,
            ),

            actionsAlignment:
                MainAxisAlignment.center,

            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Not Now'),
              ),

              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF087E53),
                ),

                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },

                child: const Text('Enable'),
              ),
            ],
          );
        },
      );

      if (accepted == null) return;

      await prefs.setBool(
        'solufine_caller_setup_shown',
        true,
      );

      if (accepted != true) return;

      final enabled = await service.enable();

      if (!enabled) {
        debugPrint('[CALLER AUTO] Enable failed');
        return;
      }

      if (!service.isScreeningRoleGranted) {
        await service.openCallerIdSettings();
      }

      debugPrint('[CALLER AUTO] Setup requested');

    } catch (error, stackTrace) {
      debugPrint('[CALLER AUTO] Error: $error');
      debugPrintStack(stackTrace: stackTrace);

    } finally {
      _initializing = false;
    }
  }
}