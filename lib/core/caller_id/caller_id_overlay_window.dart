import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'caller_overlay_host.dart';
import 'caller_screening_callback.dart';
import 'dealer_caller_data.dart';

class CallerIdOverlayWindow extends StatefulWidget {
  const CallerIdOverlayWindow({super.key});

  @override
  State<CallerIdOverlayWindow> createState() =>
      _CallerIdOverlayWindowState();
}

class _CallerIdOverlayWindowState
    extends State<CallerIdOverlayWindow> {

  final _prefs = SharedPreferencesAsync();
  final _overlayHost = CallerOverlayHost();

  Timer? _timer;

  Map<String, dynamic>? _payload;

  DealerCallerData? _caller;

  bool _reading = false;
  bool _busy = false;
  bool _loading = false;

  String _phase = 'ended';
  String _direction = 'unknown';
  String _notice = '';

  @override
  void initState() {
    super.initState();

    unawaited(_refresh());

    // Refresh caller information only.
    // This timer does not hide the caller card.

    _timer = Timer.periodic(
      const Duration(milliseconds: 350),
      (_) => unawaited(_refresh()),
    );

    debugPrint(
      '[OVERLAY UI] Centered live caller card initialized',
    );
  }

  // ==========================================================
  // REFRESH CALLER DATA
  // ==========================================================

  Future<void> _refresh() async {
    if (_reading || _busy || !mounted) return;

    _reading = true;

    try {
      final data = await readCallerCard();

      if (!mounted || _busy) return;

      if (data == null) {
        if (_caller != null) {
          setState(() {
            _payload = null;
            _caller = null;
            _loading = false;
          });
        }

        return;
      }

      if (_payload?['id'] == data['id']) return;

      final caller = DealerCallerData.fromJson(
        Map<String, dynamic>.from(
          data['caller'] as Map,
        ),
      );

      setState(() {
        _payload = data;
        _caller = caller;

        _phase =
            data['phase']?.toString() ?? 'ended';

        _direction =
            data['direction']?.toString() ??
                caller.direction;

        _loading = data['loading'] == true;

        _notice = '';
      });

      debugPrint(
        '[OVERLAY UI] Phase: $_phase',
      );

      debugPrint(
        '[OVERLAY UI] Status: ${caller.status.name}',
      );

    } catch (error) {
      debugPrint(
        '[OVERLAY UI] Refresh error: $error',
      );

    } finally {
      _reading = false;
    }
  }

  // ==========================================================
  // CLOSE CALLER CARD MANUALLY
  // ==========================================================

  Future<void> _close() async {
    if (_busy || !mounted) return;

    final data = _payload;

    if (data == null) return;

    setState(() => _busy = true);

    try {
      final closed = await closeCallerCard(
        payload: data,
        host: _overlayHost,
      );

      if (closed && mounted) {
        setState(() {
          _payload = null;
          _caller = null;
          _loading = false;
          _notice = '';
        });
      }

    } catch (error) {
      debugPrint(
        '[OVERLAY UI] Close error: $error',
      );

      if (mounted) {
        setState(() {
          _notice =
              'Unable to close caller card.';
        });
      }

    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // ==========================================================
  // DEALER VISIT / REGISTRATION
  // AVAILABLE ONLY AFTER CALL COMPLETION
  // ==========================================================

  Future<void> _proceed() async {
    if (_busy ||
        _loading ||
        _phase != 'ended' ||
        !mounted) {
      return;
    }

    setState(() => _busy = true);

    try {
      final data = await readCallerCard();

      if (data == null ||
          data['id'] != _payload?['id'] ||
          data['phase'] != 'ended' ||
          data['loading'] == true) {
        return;
      }

      final caller = DealerCallerData.fromJson(
        Map<String, dynamic>.from(
          data['caller'] as Map,
        ),
      );

      final mobile =
          normalizeDealerMobile(caller.mobile);

      final retry =
          caller.status ==
              DealerCallerStatus.lookupFailed ||
          caller.status ==
              DealerCallerStatus.multipleMatches;

      if ((caller.isRegistered || retry) &&
          mobile.isEmpty) {
        return;
      }

      final action = callerAction(caller);

      // Save pending navigation for existing
      // CallerIdNavigation implementation.

      await _prefs.setString(
        CallerStorageKeys.pendingAction,

        jsonEncode({
          'owner': data['owner'],
          'session_id': data['session_id'],
          'generation': data['generation'],
          'phase': 'ended',

          'mobile': mobile,
          'direction': caller.direction,
          'status': caller.status.name,
          'dealer_id': caller.dealerId,
          'action': action,
        }),
      );

      final current = await readCallerCard();

      if (current?['id'] != data['id']) {
        final pending = await readCallerJson(
          CallerStorageKeys.pendingAction,
        );

        if (pending?['session_id'] ==
            data['session_id']) {
          await _prefs.remove(
            CallerStorageKeys.pendingAction,
          );
        }

        return;
      }

      // Open Solufine only on explicit button click.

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

      await closeCallerCard(
        payload: data,
        host: _overlayHost,
        clearPendingAction: false,
      );

      if (mounted) {
        setState(() {
          _payload = null;
          _caller = null;
          _loading = false;
          _notice = '';
        });
      }

    } catch (error, stackTrace) {
      debugPrint(
        '[OVERLAY UI] Navigation error: $error',
      );

      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        setState(() {
          _notice =
              'Open Solufine manually to continue.';
        });
      }

    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();

    super.dispose();
  }

  // ==========================================================
  // CENTERED FLOATING WINDOW
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    if (_caller == null) {
      return const SizedBox.shrink();
    }

    return Material(
      color: Colors.transparent,

      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(5),

          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 350,
            ),

            child: CompactDealerCallerCard(
              caller: _caller,

              phase: _phase,
              direction: _direction,

              loading: _loading,
              busy: _busy,
              notice: _notice,

              onClose: _close,
              onProceed: _proceed,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// COMMON CALLER ACTION
// KEEP COMPATIBLE WITH CALLER_ID_NAVIGATION.DART
// ============================================================

String callerAction(DealerCallerData caller) {
  if (caller.isRegistered) {
    return 'dealer_visit';
  }

  if (caller.status ==
          DealerCallerStatus.lookupFailed ||
      caller.status ==
          DealerCallerStatus.multipleMatches) {
    return 'retry_lookup';
  }

  return 'dealer_registration';
}

// ============================================================
// MODERN CENTERED CALLER CARD
// ============================================================

class CompactDealerCallerCard extends StatelessWidget {
  final DealerCallerData? caller;

  final String phase;
  final String direction;

  final bool loading;
  final bool busy;

  final String notice;

  final VoidCallback onClose;
  final VoidCallback onProceed;

  const CompactDealerCallerCard({
    super.key,

    required this.caller,
    required this.onClose,
    required this.onProceed,

    this.phase = 'ended',
    this.direction = 'unknown',
    this.loading = false,
    this.busy = false,
    this.notice = '',
  });

  @override
  Widget build(BuildContext context) {
    final data = caller;

    final liveCall = phase != 'ended';

    final dark =
        Theme.of(context).brightness ==
            Brightness.dark ||
        MediaQuery.platformBrightnessOf(context) ==
            Brightness.dark;

    final background = dark
        ? const Color(0xFF233039)
        : Colors.white;

    final primary = dark
        ? const Color(0xFF82DDB0)
        : const Color(0xFF087E53);

    final textColor = dark
        ? Colors.white
        : const Color(0xFF172B24);

    final secondary = dark
        ? const Color(0xFFB5C3CA)
        : const Color(0xFF64748B);

    final iconBackground = dark
        ? const Color(0xFF174E3D)
        : const Color(0xFFE8F5EE);

    // ========================================================
    // DEALER STATUS
    // ========================================================

    final registered =
        data?.status ==
            DealerCallerStatus.registered;

    final unregistered =
        data?.status ==
            DealerCallerStatus.unregistered;

    final multiple =
        data?.status ==
            DealerCallerStatus.multipleMatches;

    final failed =
        data?.status ==
            DealerCallerStatus.lookupFailed;

    final retry = multiple || failed;

    final mobile =
        normalizeDealerMobile(data?.mobile);

    final selectedFromList =
        registered &&
        (data?.message.startsWith(
              'Selected from Dealer List.',
            ) ??
            false);

    final actualDirection =
        direction == 'unknown'
            ? data?.direction ?? 'unknown'
            : direction;

    // ========================================================
    // CALL STATUS HEADER
    // ========================================================

    final String header;

    final IconData headerIcon;

    if (liveCall &&
        actualDirection == 'incoming') {
      header = phase == 'ringing'
          ? 'Incoming call'
          : 'Incoming call in progress';

      headerIcon = Icons.call_received_rounded;

    } else if (liveCall &&
        actualDirection == 'outgoing') {
      header = 'Outgoing call';

      headerIcon = Icons.call_made_rounded;

    } else if (liveCall) {
      header = 'Call in progress';

      headerIcon = Icons.phone_in_talk_rounded;

    } else {
      header = 'Call completed';

      headerIcon = Icons.call_end_rounded;
    }

    // ========================================================
    // TITLE AND SUBTITLE
    // ========================================================

    final String title;

    final String subtitle;

    final IconData statusIcon;

    if (loading) {
      title = 'Identifying caller...';

      subtitle = 'Searching Dealer Master';

      statusIcon = Icons.person_search_rounded;

    } else if (registered) {
      title = data!.shopName.trim().isNotEmpty
          ? data.shopName
          : 'Registered Dealer';

      subtitle = selectedFromList
          ? 'Selected dealer — confirm caller'
          : 'Registered Dealer';

      statusIcon = Icons.storefront_rounded;

    } else if (unregistered) {
      title = 'New Dealer';

      subtitle = 'No matching dealer record found';

      statusIcon = Icons.person_add_alt_1_rounded;

    } else if (multiple) {
      title = 'Multiple Dealer Matches';

      subtitle = 'Verification required';

      statusIcon = Icons.groups_rounded;

    } 
    else if (failed) {
      title = 'Dealer Not Verified';

      subtitle = 'Retry dealer verification';

      statusIcon = Icons.person_search_rounded;

    } 
    else {
      title = 'Number Unavailable';

      subtitle = liveCall
          ? 'Caller number not available yet'
          : 'Caller could not be identified';

      statusIcon = Icons.phone_android_rounded;
    }

    final buttonText = registered
        ? selectedFromList
            ? 'Confirm Dealer Visit'
            : 'Dealer Visit'
        : retry
            ? 'Retry Lookup'
            : unregistered
                ? 'Dealer Registration'
                : 'Manual Registration';

    final canProceed =
        !liveCall &&
        !loading &&
        !busy &&
        data != null &&
        (!(registered || retry) ||
            mobile.isNotEmpty);

    // ========================================================
    // BODY CONTENT
    // ========================================================

    final body = Padding(
      padding: const EdgeInsets.all(12),

      child: Column(
        mainAxisSize: MainAxisSize.min,

        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          // ==================================================
          // DEALER TITLE
          // ==================================================

          Row(
            children: [
              Container(
                height: 44,
                width: 44,

                decoration: BoxDecoration(
                  color: iconBackground,

                  borderRadius:
                      BorderRadius.circular(12),
                ),

                child: loading
                    ? Padding(
                        padding:
                            const EdgeInsets.all(12),

                        child:
                            CircularProgressIndicator(
                          color: primary,
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(
                        statusIcon,
                        color: primary,
                        size: 25,
                      ),
              ),

              const SizedBox(width: 10),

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

                      style: TextStyle(
                        color: textColor,
                        fontSize: 15,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      subtitle,

                      style: TextStyle(
                        color: registered
                            ? primary
                            : secondary,

                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              if (registered &&
                  !selectedFromList)
                Icon(
                  Icons.verified_rounded,
                  color: primary,
                  size: 21,
                ),
            ],
          ),

          const SizedBox(height: 8),

          const Divider(height: 10),

          // ==================================================
          // REGISTERED DEALER INFORMATION
          // ==================================================

          if (registered && data != null) ...[
            _infoRow(
              Icons.person_outline_rounded,
              'Dealer',
              data.dealerName,
              primary,
              textColor,
              secondary,
            ),

            _infoRow(
              Icons.phone_outlined,
              'Mobile',
              data.mobile,
              primary,
              textColor,
              secondary,
            ),

            _infoRow(
              Icons.location_on_outlined,
              'Address',
              data.address,
              primary,
              textColor,
              secondary,
            ),

            // _infoRow(
            //   Icons.access_time_rounded,
            //   'Last call',
            //   data.lastCall,
            //   primary,
            //   textColor,
            //   secondary,
            // ),

            // _infoRow(
            //   Icons.calendar_today_outlined,
            //   'Last visit',
            //   data.lastVisit,
            //   primary,
            //   textColor,
            //   secondary,
            // ),

            
          ] else ...[
            _infoRow(
              Icons.phone_android_rounded,
              'Mobile',
              mobile.isEmpty
                  ? 'Not available'
                  : mobile,

              primary,
              textColor,
              secondary,
            ),

            if (!loading)
              Padding(
                padding:
                    const EdgeInsets.only(top: 5),

                child: Text(
                  unregistered
                      ? 'Registration is available after the call.'
                      : retry
                          ? 'Verification is available after the call.'
                          : 'Caller number could not be verified.',

                  style: TextStyle(
                    color: secondary,
                    fontSize: 11,
                  ),
                ),
              ),
          ],

          if (selectedFromList) ...[
            const SizedBox(height: 6),

            Text(
              data!.message,

              style: TextStyle(
                color: secondary,
                fontSize: 10,
              ),
            ),
          ],

          if (notice.isNotEmpty) ...[
            const SizedBox(height: 6),

            Text(
              notice,

              style: const TextStyle(
                color: Colors.red,
                fontSize: 11,
              ),
            ),
          ],

          const SizedBox(height: 9),

          // ==================================================
          // DURING INCOMING / OUTGOING CALL
          // ==================================================

          if (liveCall)
            SizedBox(
              width: double.infinity,

              child: OutlinedButton.icon(
                onPressed: busy ? null : onClose,

                icon: const Icon(
                  Icons.close_rounded,
                  size: 17,
                ),

                label: const Text('Close'),

                style: OutlinedButton.styleFrom(
                  foregroundColor: primary,

                  minimumSize:
                      const Size(0, 36),

                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(10),
                  ),
                ),
              ),
            )

          // ==================================================
          // AFTER CALL DISCONNECTION
          // ==================================================

          else
            Row(
              children: [
                OutlinedButton(
                  onPressed: busy ? null : onClose,

                  style: OutlinedButton.styleFrom(
                    foregroundColor: textColor,

                    minimumSize:
                        const Size(70, 38),

                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(10),
                    ),
                  ),

                  child: const Text(
                    'Close',

                    style: TextStyle(
                      fontSize: 12,
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                Expanded(
                  child: FilledButton.icon(
                    onPressed:
                        canProceed ? onProceed : null,

                    style: FilledButton.styleFrom(
                      backgroundColor:
                          const Color(0xFF087E53),

                      minimumSize:
                          const Size(0, 38),

                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 7,
                      ),

                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(10),
                      ),
                    ),

                    icon: busy || loading
                        ? const SizedBox(
                            height: 15,
                            width: 15,

                            child:
                                CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(
                            retry
                                ? Icons.refresh_rounded
                                : registered
                                    ? Icons.arrow_forward_rounded
                                    : Icons.person_add_alt_1_rounded,

                            size: 17,
                          ),

                    label: Text(
                      loading
                          ? 'Identifying...'
                          : buttonText,

                      textAlign: TextAlign.center,

                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );

    // ========================================================
    // CENTERED CARD WITH FIXED CLOSE HEADER
    // ========================================================

    return Material(
      color: background,

      elevation: 10,

      borderRadius:
          BorderRadius.circular(20),

      clipBehavior: Clip.antiAlias,

      child: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              // Keep Close accessible even when
              // dealer details require scrolling.

              Container(
                padding: const EdgeInsets.fromLTRB(
                  12,
                  2,
                  3,
                  2,
                ),

                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF064E3B),
                      Color(0xFF087E53),
                    ],
                  ),
                ),

                child: Row(
                  children: [
                    Icon(
                      headerIcon,
                      color: Colors.white,
                      size: 21,
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          const Text(
                            'Solufine Caller',

                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight:
                                  FontWeight.w700,
                            ),
                          ),

                          Text(
                            header,

                            style: const TextStyle(
                              color:
                                  Color(0xFFD1FAE5),

                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (liveCall)
                      Container(
                        width: 7,
                        height: 7,

                        decoration:
                            const BoxDecoration(
                          color: Color(0xFF86EFAC),
                          shape: BoxShape.circle,
                        ),
                      ),

                    IconButton(
                      tooltip: 'Close Caller ID',

                      onPressed:
                          busy ? null : onClose,

                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                  ],
                ),
              ),

              if (constraints.hasBoundedHeight)
                Flexible(
                  fit: FlexFit.loose,

                  child: SingleChildScrollView(
                    child: body,
                  ),
                )
              else
                body,
            ],
          );
        },
      ),
    );
  }

  // ==========================================================
  // DEALER DETAILS ROW
  // ==========================================================

  Widget _infoRow(
    IconData icon,
    String label,
    String value,
    Color primary,
    Color textColor,
    Color secondary,
  ) {
    if (value.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 3,
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(
            icon,
            color: primary,
            size: 15,
          ),

          const SizedBox(width: 7),

          SizedBox(
            width: 58,

            child: Text(
              label,

              style: TextStyle(
                color: secondary,
                fontSize: 10,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value,

              style: TextStyle(
                color: textColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}