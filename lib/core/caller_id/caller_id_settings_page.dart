import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:get_it/get_it.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

import 'caller_id_service.dart';
import 'dealer_caller_data.dart';

class CallerIdSettingsPage extends StatefulWidget {
  const CallerIdSettingsPage({super.key});

  @override
  State<CallerIdSettingsPage> createState() =>
      _CallerIdSettingsPageState();
}

class _CallerIdSettingsPageState
    extends State<CallerIdSettingsPage>
    with WidgetsBindingObserver {

  // ==========================================================
  // COLORS
  // ==========================================================

  static const Color primary = Color(0xFF087E53);
  static const Color darkGreen = Color(0xFF064E3B);
  static const Color background = Color(0xFFF4F7F6);
  static const Color textDark = Color(0xFF172B24);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color warning = Color(0xFFB45309);

  // ==========================================================
  // SERVICES
  // ==========================================================

  final CallerIdService _service =
      GetIt.I<CallerIdService>();

  final TextEditingController _mobileController =
      TextEditingController();

  final GlobalKey<FormState> _formKey =
      GlobalKey<FormState>();

  // ==========================================================
  // VARIABLES
  // ==========================================================

  Map<String, bool> _configuration = {};

  bool _loading = true;
  bool _busy = false;
  bool _refreshing = false;
  bool _refreshRequested = false;

  String _loadingMessage = 'Please wait...';
  String _configurationError = '';

  bool get _enabled => _service.enabled;

  bool _isGranted(String key) =>
      _configuration[key] == true;

  bool get _ready =>
      _enabled &&
      _isGranted('listener') &&
      _isGranted('phone') &&
      _isGranted('screeningRole') &&
      _isGranted('currentUser') &&
      _isGranted('overlay');

  // ==========================================================
  // INITIALIZATION
  // ==========================================================

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    unawaited(_refreshConfiguration());
  }

  // ==========================================================
  // REFRESH WHEN RETURNING FROM ANDROID SETTINGS
  // ==========================================================

  @override
  void didChangeAppLifecycleState(
    AppLifecycleState state,
  ) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshConfiguration());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _mobileController.dispose();

    super.dispose();
  }

  // ==========================================================
  // GET CALLER ID CONFIGURATION
  // ==========================================================

  Future<void> _refreshConfiguration() async {
    if (!mounted) return;

    if (_refreshing) {
      _refreshRequested = true;
      return;
    }

    _refreshing = true;

    try {
      if (!CallerIdService.isAndroid) return;

      final result =
          await _service.checkCallerIdConfiguration();

      if (!mounted) return;

      setState(() {
        _configuration = result;
        _configurationError = '';
      });

    } catch (error, stackTrace) {

      debugPrint(
        '[CALLER SETTINGS] Configuration error: $error',
      );

      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        setState(() {
          _configuration = {};

          _configurationError =
              'Unable to read device configuration. '
              'Please refresh.';
        });
      }

    } finally {

      _refreshing = false;

      if (mounted) {
        setState(() {
          _loading = false;
        });

        if (_refreshRequested) {
          _refreshRequested = false;

          unawaited(_refreshConfiguration());
        }
      }
    }
  }

  // ==========================================================
  // SHOW MESSAGE
  // ==========================================================

  void _showMessage(
    String message, {
    bool success = true,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),

        backgroundColor: success
            ? primary
            : Colors.red.shade700,

        behavior: SnackBarBehavior.floating,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // ==========================================================
  // COMMON ACTION HANDLER
  // ==========================================================

  Future<void> _runAction({
    required String message,
    required Future<void> Function() action,
  }) async {

    if (_busy || !mounted) return;

    setState(() {
      _busy = true;
      _loadingMessage = message;
    });

    try {

      await action();

    } catch (error, stackTrace) {

      debugPrint(
        '[CALLER SETTINGS] Action failed: $error',
      );

      debugPrintStack(stackTrace: stackTrace);

      _showMessage(
        'Unable to complete the action.',
        success: false,
      );

    } finally {

      await _refreshConfiguration();

      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  // ==========================================================
  // ENABLE / DISABLE CALLER ID
  // ==========================================================

  Future<void> _toggleCallerId(bool value) async {

    await _runAction(
      message: value
          ? 'Enabling Caller ID...'
          : 'Disabling Caller ID...',

      action: () async {

        if (value) {

          final success = await _service.enable();

          if (!success) {
            _showMessage(
              'Unable to enable Caller ID.',
              success: false,
            );

            return;
          }

          if (!_service.isScreeningRoleGranted) {

            await _service.openCallerIdSettings();
            if (!mounted) return;
            _showMessage(
              'Phone listener enabled. '
              'Please grant the Caller ID role.',
              success: false,
            );

          } else {

            _showMessage(
              'Smart Caller ID enabled.',
            );
          }

        } else {

          await _service.disable();

          _showMessage(
            'Smart Caller ID disabled.',
          );
        }
      },
    );
  }

  // ==========================================================
  // REQUEST ANDROID PERMISSION
  // ==========================================================

  Future<void> _requestPermission(
    Permission permission,
    String permissionName,
  ) async {

    await _runAction(
      message: 'Checking $permissionName...',

      action: () async {

        final status = await permission.request();

        if (status.isPermanentlyDenied) {

          _showMessage(
            'Please allow $permissionName '
            'from Android settings.',
            success: false,
          );

          await openAppSettings();

          return;
        }

        _showMessage(
          status.isGranted
              ? '$permissionName granted'
              : '$permissionName not granted',

          success: status.isGranted,
        );
      },
    );
  }

  // ==========================================================
  // REQUEST OVERLAY PERMISSION
  // ==========================================================

  Future<void> _requestOverlayPermission() async {

    await _runAction(
      message: 'Opening overlay settings...',

      action: () async {

        final granted =
            await FlutterOverlayWindow.isPermissionGranted();

        if (granted) {

          _showMessage(
            'Overlay permission already granted.',
          );

          return;
        }

        await FlutterOverlayWindow.requestPermission();
      },
    );
  }

  // ==========================================================
  // REQUEST CALLER ID ROLE
  // ==========================================================

  Future<void> _requestCallerIdRole() async {

    await _runAction(
      message: 'Opening Caller ID settings...',

      action: () async {

        if (_service.isScreeningRoleGranted) {

          _showMessage(
            'Solufine already holds the Caller ID role.',
          );

          return;
        }

        await _service.openCallerIdSettings();

        // Permission result will be refreshed
        // when the application resumes.
      },
    );
  }

  // ==========================================================
  // TEST REGISTERED DEALER
  // ==========================================================

  Future<void> _testDealerLookup() async {

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (!_enabled) {

      _showMessage(
        'Please enable Smart Caller ID first.',
        success: false,
      );

      return;
    }

    if (_service.callActive) {

      _showMessage(
        'Please disconnect the active call.',
        success: false,
      );

      return;
    }

    FocusScope.of(context).unfocus();

    final mobile = normalizeDealerMobile(
      _mobileController.text,
    );

    await _runAction(
      message: 'Searching dealer database...',

      action: () async {

        if (!await _service.isCurrentUser()) {

          _showMessage(
            'Employee session is unavailable.',
            success: false,
          );

          return;
        }

        debugPrint(
          '[CALLER SETTINGS] Manual dealer lookup started',
        );

        await _service.testLookup(mobile);

        // Actual lookup result is displayed
        // by the existing Caller ID overlay.
      },
    );
  }

  // ==========================================================
  // TEST FLOATING DIALOG
  // ==========================================================

  Future<void> _testOverlay() async {

    if (!_enabled) {

      _showMessage(
        'Please enable Smart Caller ID first.',
        success: false,
      );

      return;
    }

    if (_service.callActive) {

      _showMessage(
        'Please disconnect the active call.',
        success: false,
      );

      return;
    }

    await _runAction(
      message: 'Opening floating dialog...',

      action: () async {

        if (!await _service.isCurrentUser()) {

          _showMessage(
            'Employee session is unavailable.',
            success: false,
          );

          return;
        }

        final granted =
            await FlutterOverlayWindow.isPermissionGranted();

        if (!granted) {

          await FlutterOverlayWindow.requestPermission();

          _showMessage(
            'Grant overlay permission and test again.',
            success: false,
          );

          return;
        }

        await _service.testOverlay();
      },
    );
  }

  // ==========================================================
  // PRINT AND COPY DEBUG CONFIGURATION
  // ==========================================================

  Future<void> _printConfiguration() async {

    await _runAction(
      message: 'Checking configuration...',

      action: () async {

        final result =
            await _service.checkCallerIdConfiguration();

        final report = StringBuffer();

        report.writeln(
          'SOLUFINE CALLER ID CONFIGURATION',
        );

        report.writeln(
          '--------------------------------',
        );

        result.forEach((key, value) {
          report.writeln('$key: $value');
        });

        debugPrint(report.toString());

        await Clipboard.setData(
          ClipboardData(
            text: report.toString(),
          ),
        );

        _showMessage(
          'Debug configuration copied successfully.',
        );
      },
    );
  }

  // ==========================================================
  // MAIN UI
  // ==========================================================

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: textDark,
        elevation: 0,

        title: const Text(
          'Smart Caller ID',

          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),

        actions: [

          IconButton(
            tooltip: 'Refresh configuration',

            onPressed: _busy
                ? null
                : _refreshConfiguration,

            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),
        ],
      ),

      body: !CallerIdService.isAndroid
          ? _unsupportedPlatform()
          : _loading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: primary,
                  ),
                )
              : Stack(
                  children: [

                    RefreshIndicator(
                      color: primary,

                      onRefresh:
                          _refreshConfiguration,

                      child: SingleChildScrollView(
                        physics:
                            const AlwaysScrollableScrollPhysics(),

                        padding:
                            const EdgeInsets.all(16),

                        child: Center(
                          child: ConstrainedBox(
                            constraints:
                                const BoxConstraints(
                              maxWidth: 600,
                            ),

                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,

                              children: [

                                _buildHeader(),

                                const SizedBox(height: 16),

                                _buildReadinessCard(),

                                const SizedBox(height: 22),

                                _sectionTitle(
                                  'Device configuration',
                                  'Check your Android permissions',
                                ),

                                const SizedBox(height: 12),

                                _buildPermissionCard(),

                                const SizedBox(height: 16),

                                _buildRoleButton(),

                                const SizedBox(height: 24),

                                _sectionTitle(
                                  'Dealer lookup test',
                                  'Search your existing server database',
                                ),

                                const SizedBox(height: 12),

                                _buildDealerTestCard(),

                                const SizedBox(height: 24),

                                _sectionTitle(
                                  'Testing & diagnostics',
                                  'Test the individual Caller ID features',
                                ),

                                const SizedBox(height: 12),

                                _buildTestActions(),

                                const SizedBox(height: 20),

                                _buildInformationCard(),

                                const SizedBox(height: 24),

                                const Center(
                                  child: Text(
                                    'Solufine Agritech • Smart Caller ID',

                                    style: TextStyle(
                                      fontSize: 12,
                                      color: textSecondary,
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    if (_busy)
                      _buildLoadingOverlay(),
                  ],
                ),
    );
  }

  // ==========================================================
  // HEADER
  // ==========================================================

  Widget _buildHeader() {

    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            darkGreen,
            primary,
          ],

          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),

        borderRadius: BorderRadius.circular(22),

        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),

      child: Column(
        children: [

          Row(
            children: [

              Container(
                height: 58,
                width: 58,

                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: 0.16,
                  ),

                  borderRadius:
                      BorderRadius.circular(18),
                ),

                child: const Icon(
                  Icons.phone_in_talk_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),

              const SizedBox(width: 14),

              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [

                    Text(
                      'Solufine Smart Caller',

                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),

                    SizedBox(height: 5),

                    Text(
                      'Automatic dealer identification',

                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFFD1FAE5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Divider(
            color: Colors.white.withValues(
              alpha: 0.20,
            ),
          ),

          const SizedBox(height: 4),

          Row(
            children: [

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [

                    const Text(
                      'Enable Caller ID',

                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      _enabled
                          ? 'Phone monitoring enabled'
                          : 'Phone monitoring disabled',

                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFD1FAE5),
                      ),
                    ),
                  ],
                ),
              ),

              Switch(
                value: _enabled,

                activeThumbColor: Colors.white,

                activeTrackColor:
                    const Color(0xFF6EE7B7),

                onChanged:
                    _busy ? null : _toggleCallerId,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // CONFIGURATION STATUS CARD
  // ==========================================================

  Widget _buildReadinessCard() {

    final ready = _ready;

    final color = ready ? primary : warning;

    String description;

    if (_configurationError.isNotEmpty) {

      description = _configurationError;

    } else if (!_enabled) {

      description =
          'Enable Smart Caller ID to monitor incoming calls.';

    } else if (!_isGranted('screeningRole')) {

      description =
          'Select Solufine as the default Caller ID '
          'and spam application.';

    } else if (!_isGranted('phone')) {

      description =
          'Phone permission is required.';

    } else if (!_isGranted('listener')) {

      description =
          'Phone listener is not running. '
          'Disable and enable Caller ID again.';

    } else if (!_isGranted('currentUser')) {

      description =
          'Employee session is unavailable. '
          'Please login again.';

    } else if (!_isGranted('overlay')) {

      description =
          'Allow display over other apps '
          'to show the floating dialog.';

    } else if (!_isGranted('contacts')) {

      description =
          'Incoming caller configuration is ready, '
          'but saved-contact screening requires '
          'Contacts permission.';

    } else {

      description =
          'Configuration is ready. Receive a real '
          'incoming call to verify number capture.';
    }

    return Container(
      padding: const EdgeInsets.all(15),

      decoration: BoxDecoration(
        color: ready
            ? const Color(0xFFE7F7EF)
            : const Color(0xFFFFF4DD),

        borderRadius: BorderRadius.circular(15),

        border: Border.all(
          color: color.withValues(alpha: 0.15),
        ),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Icon(
            ready
                ? Icons.verified_rounded
                : Icons.info_outline_rounded,

            color: color,
            size: 25,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                Text(
                  ready
                      ? 'Configuration ready'
                      : 'Configuration required',

                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  description,

                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: textDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // SECTION TITLE
  // ==========================================================

  Widget _sectionTitle(
    String title,
    String description,
  ) {

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [

        Text(
          title,

          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: textDark,
          ),
        ),

        const SizedBox(height: 4),

        Text(
          description,

          style: const TextStyle(
            fontSize: 12,
            color: textSecondary,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // COMMON CARD
  // ==========================================================

  Widget _card({
    required Widget child,
  }) {

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(18),

        border: Border.all(
          color: const Color(0xFFE5EDE9),
        ),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.025,
            ),

            blurRadius: 10,

            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: child,
    );
  }

  // ==========================================================
  // DEVICE PERMISSIONS
  // ==========================================================

  Widget _buildPermissionCard() {

    return _card(
      child: Column(
        children: [

          _permissionTile(
            icon: Icons.phone_rounded,

            title: 'Phone permission',

            description:
                'Detect incoming and disconnected calls',

            keyName: 'phone',

            onTap: () => _requestPermission(
              Permission.phone,
              'Phone permission',
            ),
          ),

          const Divider(height: 22),

          _permissionTile(
            icon: Icons.contacts_rounded,

            title: 'Contacts permission',

            description:
                'Enable screening of saved contacts',

            keyName: 'contacts',

            onTap: () => _requestPermission(
              Permission.contacts,
              'Contacts permission',
            ),
          ),

          const Divider(height: 22),

          _permissionTile(
            icon: Icons.notifications_rounded,

            title: 'Notification permission',

            description:
                'Display service notifications',

            keyName: 'notification',

            onTap: () => _requestPermission(
              Permission.notification,
              'Notification permission',
            ),
          ),

          const Divider(height: 22),

          _permissionTile(
            icon: Icons.layers_rounded,

            title: 'Overlay permission',

            description:
                'Display floating Caller ID dialog',

            keyName: 'overlay',

            onTap: _requestOverlayPermission,
          ),

          const Divider(height: 22),

          _permissionTile(
            icon: Icons.sensors_rounded,

            title: 'Phone listener',

            description:
                'Monitor Android call events',

            keyName: 'listener',
          ),

          const Divider(height: 22),

          _permissionTile(
            icon: Icons.shield_rounded,

            title: 'Caller ID role',

            description:
                'Required for incoming number capture',

            keyName: 'screeningRole',

            onTap: _requestCallerIdRole,
          ),

          const Divider(height: 22),

          _permissionTile(
            icon: Icons.person_rounded,

            title: 'Employee session',

            description:
                'Authenticated dealer API access',

            keyName: 'currentUser',
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // SINGLE PERMISSION TILE
  // ==========================================================

  Widget _permissionTile({
    required IconData icon,
    required String title,
    required String description,
    required String keyName,
    Future<void> Function()? onTap,
  }) {

    final status = _configuration[keyName];

    final granted = status == true;

    final color = granted
        ? primary
        : status == null
            ? textSecondary
            : warning;

    return Material(
      color: Colors.transparent,

      child: InkWell(
        borderRadius: BorderRadius.circular(12),

        onTap: _busy || onTap == null
            ? null
            : () async {
                await onTap();
              },

        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 4,
          ),

          child: Row(
            children: [

              Container(
                height: 44,
                width: 44,

                decoration: BoxDecoration(
                  color: color.withValues(
                    alpha: 0.10,
                  ),

                  borderRadius:
                      BorderRadius.circular(13),
                ),

                child: Icon(
                  icon,
                  color: color,
                  size: 23,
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

                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textDark,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      description,

                      style: const TextStyle(
                        fontSize: 11,
                        color: textSecondary,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      status == null
                          ? 'Not checked'
                          : granted
                              ? 'Ready'
                              : 'Action required',

                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),

              Icon(
                granted
                    ? Icons.check_circle_rounded
                    : onTap != null
                        ? Icons.chevron_right_rounded
                        : Icons.info_outline_rounded,

                color: color,
                size: 23,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // COMMON GREEN BUTTON
  // ==========================================================

  Widget _primaryButton({
    required IconData icon,
    required String title,
    required VoidCallback? onPressed,
  }) {

    return SizedBox(
      width: double.infinity,

      child: ElevatedButton.icon(
        onPressed: _busy ? null : onPressed,

        icon: Icon(icon, size: 21),

        label: Text(
          title,

          textAlign: TextAlign.center,

          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),

        style: ElevatedButton.styleFrom(
          backgroundColor: primary,

          foregroundColor: Colors.white,

          elevation: 0,

          minimumSize: const Size.fromHeight(50),

          padding: const EdgeInsets.symmetric(
            vertical: 14,
            horizontal: 12,
          ),

          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // DEFAULT CALLER ID ROLE BUTTON
  // ==========================================================

  Widget _buildRoleButton() {

    return _primaryButton(
      icon: Icons.verified_user_outlined,

      title: _isGranted('screeningRole')
          ? 'Caller ID Role Granted'
          : 'Set as Default Caller ID App',

      onPressed: _requestCallerIdRole,
    );
  }

  // ==========================================================
  // DEALER SEARCH TEST
  // ==========================================================

  Widget _buildDealerTestCard() {

    return _card(
      child: Form(
        key: _formKey,

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            const Text(
              'Registered dealer mobile number',

              style: TextStyle(
                fontSize: 13,
                color: textDark,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 12),

            TextFormField(
              controller: _mobileController,

              enabled: !_busy,

              keyboardType: TextInputType.phone,

              textInputAction:
                  TextInputAction.search,

              inputFormatters: [

                LengthLimitingTextInputFormatter(20),
              ],

              validator: (value) {

                if (normalizeDealerMobile(value)
                    .isEmpty) {

                  return 'Enter a valid Indian mobile number';
                }

                return null;
              },

              onFieldSubmitted: (_) {

                if (!_busy) {
                  unawaited(_testDealerLookup());
                }
              },

              decoration: InputDecoration(
                hintText: 'Enter mobile number',

                prefixIcon: const Icon(
                  Icons.phone_android_rounded,
                  color: primary,
                ),

                suffixIcon: IconButton(
                  tooltip: 'Clear number',

                  onPressed: _busy
                      ? null
                      : _mobileController.clear,

                  icon: const Icon(
                    Icons.close_rounded,
                    size: 20,
                  ),
                ),

                filled: true,

                fillColor:
                    const Color(0xFFF8FAF9),

                contentPadding:
                    const EdgeInsets.all(15),

                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(13),
                ),

                enabledBorder: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(13),

                  borderSide: const BorderSide(
                    color: Color(0xFFDCE7E1),
                  ),
                ),

                focusedBorder: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(13),

                  borderSide: const BorderSide(
                    color: primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            _primaryButton(
              icon: Icons.search_rounded,

              title: 'Search Registered Dealer',

              onPressed: _testDealerLookup,
            ),

            const SizedBox(height: 12),

            const Text(
              'Enter an existing dealer number to test '
              'your Dealer List API without making a call.',

              style: TextStyle(
                fontSize: 11,
                height: 1.5,
                color: textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // TEST ACTIONS
  // ==========================================================

  Widget _buildTestActions() {

    return _card(
      child: Column(
        children: [

          _actionTile(
            icon: Icons.web_asset_rounded,

            title: 'Test Floating Dialog',

            description:
                'Verify overlay without a phone call',

            onTap: _testOverlay,
          ),

          const Divider(height: 24),

          _actionTile(
            icon: Icons.terminal_rounded,

            title: 'Print Debug Configuration',

            description:
                'Print and copy all configuration values',

            onTap: _printConfiguration,
          ),

          const Divider(height: 24),

          _actionTile(
            icon: Icons.settings_rounded,

            title: 'Open Android Settings',

            description:
                'Manage application permissions',

            onTap: () async {

              await _runAction(
                message: 'Opening Android settings...',

                action: () async {
                  await openAppSettings();
                },
              );
            },
          ),

          const Divider(height: 24),

          _actionTile(
            icon: Icons.refresh_rounded,

            title: 'Refresh Configuration',

            description:
                'Reload permission and service status',

            onTap: _refreshConfiguration,
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // SINGLE ACTION TILE
  // ==========================================================

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String description,
    required Future<void> Function() onTap,
  }) {

    return Material(
      color: Colors.transparent,

      child: InkWell(
        borderRadius: BorderRadius.circular(12),

        onTap: _busy
            ? null
            : () async {
                await onTap();
              },

        child: Row(
          children: [

            Container(
              height: 44,
              width: 44,

              decoration: BoxDecoration(
                color: const Color(0xFFE8F5EE),

                borderRadius:
                    BorderRadius.circular(12),
              ),

              child: Icon(
                icon,
                color: primary,
                size: 23,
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

                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textDark,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    description,

                    style: const TextStyle(
                      fontSize: 11,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.chevron_right_rounded,
              color: textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // INFORMATION CARD
  // ==========================================================

  Widget _buildInformationCard() {

    return Container(
      padding: const EdgeInsets.all(15),

      decoration: BoxDecoration(
        color: const Color(0xFFEAF3FF),

        borderRadius: BorderRadius.circular(15),
      ),

      child: const Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Icon(
            Icons.info_outline_rounded,
            color: Color(0xFF2563EB),
            size: 22,
          ),

          SizedBox(width: 10),

          Expanded(
            child: Text(
              'Smart Caller ID retrieves dealer information '
              'from your existing server database. '
              'Android may not provide every caller number. '
              'A successful manual dealer search does not '
              'guarantee automatic caller-number capture.',

              style: TextStyle(
                fontSize: 12,
                height: 1.6,
                color: Color(0xFF1E40AF),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // UNSUPPORTED PLATFORM
  // ==========================================================

  Widget _unsupportedPlatform() {

    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),

        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [

            Icon(
              Icons.phone_android_rounded,
              color: primary,
              size: 65,
            ),

            SizedBox(height: 20),

            Text(
              'Android feature',

              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            SizedBox(height: 8),

            Text(
              'Smart Caller ID is available on '
              'supported Android devices.',

              textAlign: TextAlign.center,

              style: TextStyle(
                fontSize: 13,
                color: textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // LOADING DIALOG
  // ==========================================================

  Widget _buildLoadingOverlay() {

    return Positioned.fill(
      child: Stack(
        children: [

          ModalBarrier(
            dismissible: false,

            color: Colors.black.withValues(
              alpha: 0.18,
            ),
          ),

          Center(
            child: Container(
              constraints: const BoxConstraints(
                maxWidth: 280,
              ),

              padding: const EdgeInsets.all(24),

              decoration: BoxDecoration(
                color: Colors.white,

                borderRadius:
                    BorderRadius.circular(18),
              ),

              child: Column(
                mainAxisSize: MainAxisSize.min,

                children: [

                  const CircularProgressIndicator(
                    color: primary,
                  ),

                  const SizedBox(height: 18),

                  Text(
                    _loadingMessage,

                    textAlign: TextAlign.center,

                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}