import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'caller_id_service.dart';
import 'caller_id_lifecycle.dart';
import 'caller_id_settings_page.dart';
import 'caller_screening_callback.dart' show CallerStorageKeys;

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

      // Older builds marked setup shown before Android finished granting
      // permissions. A missing enabled value is not a completed setup.
      const declinedKey = 'solufine_caller_setup_declined';
      final declined = await prefs.getBool(declinedKey) ?? false;
      final saved = await prefs.getBool(CallerStorageKeys.enabled);
      if (!context.mounted || saved == false || declined) return;
      if (saved == true) {
        if (!service.enabled || !service.isScreeningRoleGranted) {
          _showSetupHelp(context, service);
        }
        return;
      }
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
              'during incoming and outgoing calls.\n\n'
              'Allow phone access and display over other apps. '
              'Then select Solufine as your Caller ID and spam app.',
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

      if (!accepted) {
        await prefs.setBool(declinedKey, true);
        return;
      }

      final enabled = await service.enable();
      if (!enabled) {
        debugPrint('[CALLER AUTO] Enable failed');
        if (context.mounted) _showSetupHelp(context, service);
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

  static void _showSetupHelp(BuildContext context, CallerIdService service) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(service.enabled
            ? 'Select Solufine as your Caller ID and spam app.'
            : 'Caller ID could not start. Check phone and overlay access.'),
        action: SnackBarAction(
          label: 'Set up',
          onPressed: () async {
            if (!context.mounted) return;
            if (service.enabled) {
              await service.openCallerIdSettings();
            } else {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CallerIdSettingsPage(),
                ),
              );
            }
          },
        ),
      ),
    );
  }
}