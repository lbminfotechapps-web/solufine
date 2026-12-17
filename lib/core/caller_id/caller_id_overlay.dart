import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';

import 'package:flutter_overlay_window/flutter_overlay_window.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'caller_screening_callback.dart';
import 'dealer_caller_data.dart';

// ==========================================
// OVERLAY ENTRY WIDGET
// ==========================================

class CallerIdOverlay extends StatefulWidget {
  const CallerIdOverlay({super.key});

  @override
  State<CallerIdOverlay> createState() =>
      _CallerIdOverlayState();
}

class _CallerIdOverlayState
    extends State<CallerIdOverlay> {

  final SharedPreferencesAsync _prefs =
      SharedPreferencesAsync();

  Map<String, dynamic>? _payload;

  DealerCallerData? _caller;

  Timer? _timer;

  bool _reading = false;
  bool _busy = false;
  bool _closing = false;

  String _error = '';

  @override
  void initState() {
    super.initState();

    _loadCaller();

    _timer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => _loadCaller(),
    );
  }

  // ==========================================
  // LOAD TEMPORARY CALLER DATA
  // ==========================================

  Future<void> _loadCaller() async {
    if (_reading || _closing || _busy) return;

    _reading = true;

    try {
      final data = await readCallerJson(
        CallerStorageKeys.overlayData,
      );

      if (!mounted) return;

      if (data == null) {
        await _dismiss();
        return;
      }

      final expiresAt = data['expires_at'];

      final enabled = await _prefs.getBool(
        CallerStorageKeys.enabled,
      ) ?? false;

      final owner = await _prefs.getString(
        CallerStorageKeys.owner,
      );

      if (!enabled ||
          data['owner'] != owner ||
          expiresAt is! int ||
          DateTime.now().millisecondsSinceEpoch >= expiresAt) {
        await _dismiss();
        return;
      }

      final caller = data['caller'];

      if (caller is! Map || !mounted) return;

      if (_payload?['id'] == data['id']) {
        return;
      }

      setState(() {
        _payload = data;

        _caller = DealerCallerData.fromJson(
          Map<String, dynamic>.from(caller),
        );
      });
    } finally {
      _reading = false;
    }
  }

  // ==========================================
  // OK / REGISTER / RETRY
  // ==========================================

  Future<void> _proceed() async {
    if (_busy || _payload == null || _caller == null) {
      return;
    }

    setState(() {
      _busy = true;
      _error = '';
    });

    try {
      final owner = await _prefs.getString(
        CallerStorageKeys.owner,
      );

      if (owner != _payload!['owner']) {
        await _dismiss();
        return;
      }

      // Send only the necessary navigation information.

      await _prefs.setString(
        CallerStorageKeys.pendingAction,

        jsonEncode({
          'owner': owner,
          'mobile': _caller!.mobile,
          'direction': _caller!.direction,
          'status': _caller!.status.name,

          'expires_at': DateTime.now()
              .add(const Duration(minutes: 2))
              .millisecondsSinceEpoch,
        }),
      );

      // Bring your existing Solufine activity forward.

      const intent = AndroidIntent(
        action: 'android.intent.action.MAIN',

        category: 'android.intent.category.LAUNCHER',

        package: 'com.lbm.solufine',

        componentName:
            'com.lbm.solufine.MainActivity',

        flags: [
          Flag.FLAG_ACTIVITY_NEW_TASK,
        ],
      );

      await intent.launch();

      await _dismiss();
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error =
            'Please open Solufine manually '
            'to continue your selected action.';
      });
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // ==========================================
  // CANCEL / CLOSE
  // ==========================================

  Future<void> _dismiss() async {
    if (_closing) return;

    _closing = true;

    _timer?.cancel();

    final current = await readCallerJson(
      CallerStorageKeys.overlayData,
    );

    if (_payload == null ||
        current?['id'] == _payload?['id']) {
      await _prefs.remove(
        CallerStorageKeys.overlayData,
      );
    }

    await FlutterOverlayWindow.closeOverlay();
  }

  @override
  void dispose() {
    _timer?.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_caller == null) {
      return const Material(
        color: Colors.transparent,
        child: SizedBox.shrink(),
      );
    }

    return Material(
      color: Colors.transparent,

      child: Padding(
        padding: const EdgeInsets.all(10),

        child: DealerAfterCallCard(
          caller: _caller!,
          onCancel: _dismiss,
          onProceed: _busy ? null : _proceed,
          error: _error,
          busy: _busy,
        ),
      ),
    );
  }
}

// ==========================================
// REUSABLE MODERN CALLER CARD
// ==========================================

class DealerAfterCallCard extends StatelessWidget {
  final DealerCallerData caller;

  final VoidCallback onCancel;
  final VoidCallback? onProceed;

  final bool busy;
  final String error;

  const DealerAfterCallCard({
    super.key,
    required this.caller,
    required this.onCancel,
    required this.onProceed,
    this.busy = false,
    this.error = '',
  });

  bool get registered => caller.isRegistered;

  bool get unregistered => caller.isUnregistered;

  bool get canRetry =>
      caller.status == DealerCallerStatus.lookupFailed;

  bool get hasAction =>
      registered || unregistered || canRetry;

  Color get primaryColor {
    if (registered) {
      return const Color(0xFF087E53);
    }

    if (unregistered) {
      return const Color(0xFF245686);
    }

    return const Color(0xFF475569);
  }

  String get title {
    if (registered) {
      return caller.shopName.isEmpty
          ? 'Registered Dealer'
          : caller.shopName;
    }

    if (unregistered) {
      return 'New Dealer Opportunity';
    }

    if (caller.status ==
        DealerCallerStatus.multipleMatches) {
      return 'Multiple Dealers Found';
    }

    if (caller.status ==
        DealerCallerStatus.numberUnavailable) {
      return 'Number Unavailable';
    }

    return 'Unable to Verify Dealer';
  }

  String get subtitle {
    if (registered) return 'Registered Solufine Dealer';

    if (unregistered) return 'Dealer not found';

    return 'Verification required';
  }

  String get buttonText {
    if (registered) return 'OK - Dealer Visit';

    if (unregistered) return 'Register Dealer';

    return 'Retry Lookup';
  }

  String get directionText {
    if (caller.direction == 'incoming') {
      return 'INCOMING CALL ENDED';
    }

    if (caller.direction == 'outgoing') {
      return 'OUTGOING CALL ENDED';
    }

    return 'CALL ENDED';
  }

  String displayValue(String value) {
    return value.trim().isEmpty
        ? 'Not available'
        : value;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(24),

        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),

      child: Column(
        mainAxisSize: MainAxisSize.min,

        children: [
          // ======================================
          // GRADIENT HEADER
          // ======================================

          Container(
            padding: const EdgeInsets.all(16),

            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  primaryColor,
                  Color.lerp(
                    primaryColor,
                    Colors.black,
                    0.25,
                  )!,
                ],
              ),
            ),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,

                      decoration: BoxDecoration(
                        color: Colors.white,

                        borderRadius:
                            BorderRadius.circular(10),
                      ),

                      child: Icon(
                        Icons.eco_rounded,
                        color: primaryColor,
                      ),
                    ),

                    const SizedBox(width: 10),

                    const Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          Text(
                            'Solufine Smart Caller',

                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          Text(
                            'Dealer Relationship Assistant',

                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),

                    IconButton(
                      onPressed: onCancel,

                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Icon(
                      caller.direction == 'incoming'
                          ? Icons.call_received
                          : caller.direction == 'outgoing'
                              ? Icons.call_made
                              : Icons.call_end,

                      color: Colors.white70,
                      size: 16,
                    ),

                    const SizedBox(width: 6),

                    Text(
                      directionText,

                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,

                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: 0.14,
                        ),

                        borderRadius:
                            BorderRadius.circular(16),
                      ),

                      child: Icon(
                        registered
                            ? Icons.storefront_rounded
                            : unregistered
                                ? Icons.person_add_alt_1
                                : Icons.info_outline,

                        color: Colors.white,
                        size: 30,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow:
                                TextOverflow.ellipsis,

                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            subtitle,

                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (registered)
                      const Icon(
                        Icons.verified_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                  ],
                ),
              ],
            ),
          ),

          // ======================================
          // SCROLLABLE DEALER INFORMATION
          // ======================================

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  _detail(
                    Icons.storefront_outlined,
                    'Shop Name',
                    displayValue(caller.shopName),
                  ),

                  const SizedBox(height: 10),

                  _detail(
                    Icons.person_outline,
                    'Dealer Name',
                    displayValue(caller.dealerName),
                  ),

                  const SizedBox(height: 10),

                  _detail(
                    Icons.phone_outlined,
                    'Mobile Number',
                    displayValue(caller.mobile),
                  ),

                  const SizedBox(height: 10),

                  _detail(
                    Icons.location_on_outlined,
                    'Shop Address',
                    displayValue(caller.address),
                  ),

                  if (registered) ...[
                    const SizedBox(height: 14),

                    // Row(
                    //   children: [
                    //     Expanded(
                    //       child: _historyCard(
                    //         icon: Icons.call_outlined,
                    //         label: 'Last Call',
                    //         value: caller.lastCall,
                    //       ),
                    //     ),

                    //     const SizedBox(width: 10),

                    //     Expanded(
                    //       child: _historyCard(
                    //         icon: Icons.calendar_today,
                    //         label: 'Last Visit',
                    //         value: caller.lastVisit,
                    //       ),
                    //     ),
                    //   ],
                    // ),
                  ],

                  if (!registered) ...[
                    const SizedBox(height: 14),

                    Container(
                      width: double.infinity,

                      padding: const EdgeInsets.all(12),

                      decoration: BoxDecoration(
                        color: primaryColor.withValues(
                          alpha: 0.06,
                        ),

                        borderRadius:
                            BorderRadius.circular(12),
                      ),

                      child: Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          Icon(
                            Icons.info_outline,
                            color: primaryColor,
                            size: 20,
                          ),

                          const SizedBox(width: 8),

                          Expanded(
                            child: Text(
                              unregistered
                                  ? 'Mobile number will be '
                                    'automatically filled '
                                    'in the registration form. '
                                    'Enter the dealer details '
                                    'before saving.'
                                  : caller.message,

                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.4,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (error.isNotEmpty) ...[
                    const SizedBox(height: 8),

                    Text(
                      error,

                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // ======================================
          // ACTION BUTTONS
          // ======================================

          Padding(
            padding: const EdgeInsets.fromLTRB(
              16, 8, 16, 12,
            ),

            child: Row(
              children: [
                OutlinedButton(
                  onPressed: onCancel,

                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        const Color(0xFF64748B),

                    minimumSize: const Size(80, 44),

                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(12),
                    ),
                  ),

                  child: Text(
                    hasAction ? 'Cancel' : 'Close',
                  ),
                ),

                if (hasAction) ...[
                  const SizedBox(width: 10),

                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onProceed,

                      style: FilledButton.styleFrom(
                        backgroundColor: primaryColor,

                        minimumSize:
                            const Size(0, 44),

                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(12),
                        ),
                      ),

                      icon: busy
                          ? const SizedBox(
                              height: 17,
                              width: 17,

                              child:
                                  CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              registered
                                  ? Icons.assignment_turned_in
                                  : unregistered
                                      ? Icons.person_add_alt_1
                                      : Icons.refresh,

                              size: 18,
                            ),

                      label: Text(
                        busy ? 'Opening...' : buttonText,

                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.only(bottom: 10),

            child: Text(
              'Powered by Solufine',
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // DETAIL ROW
  // ==========================================

  Widget _detail(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Container(
          width: 36,
          height: 36,

          decoration: BoxDecoration(
            color: primaryColor.withValues(
              alpha: 0.08,
            ),

            borderRadius: BorderRadius.circular(10),
          ),

          child: Icon(
            icon,
            color: primaryColor,
            size: 19,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Text(
                label,

                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                value,

                style: TextStyle(
                  color: value == 'Not available'
                      ? Colors.grey
                      : const Color(0xFF172B25),

                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // HISTORY CARD
  // ==========================================

  Widget _historyCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),

      decoration: BoxDecoration(
        color: const Color(0xFFF1F6F3),

        borderRadius: BorderRadius.circular(12),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(
            icon,
            color: primaryColor,
            size: 19,
          ),

          const SizedBox(height: 5),

          Text(
            label,

            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 11,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            value.isEmpty || value.startsWith('0000-00-00')
                ? 'Not recorded'
                : value,

            maxLines: 2,

            overflow: TextOverflow.ellipsis,

            style: const TextStyle(
              color: Color(0xFF172B25),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}