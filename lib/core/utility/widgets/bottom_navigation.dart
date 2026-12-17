import 'dart:async';

import 'package:solufine/core/api_constant/dio_client.dart';
import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'package:solufine/core/utility/auto_logout_service.dart';
import 'package:solufine/core/utility/tab_refresh.dart';
import 'package:solufine/core/di/auth_di.dart';
import 'package:solufine/features/auth/provider/auth_provider.dart';
import 'package:solufine/core/router/app_router.dart';
import 'package:solufine/core/secure_storage/secure_storage.dart';
import 'package:solufine/core/theme/app_colors.dart';
import 'package:solufine/features/home/presentation/home_bloc/home_bloc.dart';
import 'package:solufine/features/home/presentation/home_bloc/home_event.dart';
import 'package:solufine/features/home/presentation/quick_aceess_bloc/quick_access_event.dart';
import 'package:solufine/features/home/presentation/quick_aceess_bloc/quick_acess_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

// NEW START

import 'package:solufine/core/responsive/platform_layout.dart';
import 'package:solufine/features/home/presentation/desktop/desktop_theme.dart';
import 'package:solufine/features/home/presentation/desktop/desktop_navigation_sidebar.dart';
import 'package:solufine/core/di/fertilizer_di.dart';

// NEW END

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<HomeShell> createState() => HomeShellState();
}

//class HomeShellState extends State<HomeShell> {

class HomeShellState extends State<HomeShell> with WidgetsBindingObserver {


  // NEW START

bool _desktopSidebarCollapsed = false;
final GlobalKey<ScaffoldState> _desktopScaffoldKey =
    GlobalKey<ScaffoldState>();
// NEW END

  GoRouterDelegate? _routerDelegate;
  late final AuthProvider _authProvider;

  // NEW: AUTO LOGOUT VARIABLES
  final _autoLogoutService = AutoLogoutService(DioClient());
  int _authGeneration = 0;
  Timer? _sessionCheckTimer;
  Future<bool>? _sessionCheck;
  bool _isRefreshingHome = false;
  bool _isAutoLoggingOut = false;
  bool _refreshPending = false;

 // List<int> get _visibleTabIndices => _userId > 0 ? [0, 1, 2, 3] : [0, 3];

  // UPDATED
List<int> get _visibleTabIndices {
  if (_userId <= 0) {
    return [0, 3];
  }

  if (PlatformLayout.isDesktopLayout) {
    return [0, 1, 2, 3, 4];
  }

  return [0, 1, 2, 3];
}

  int _userId = 0;
  String _username = 'user';

  bool _isUserLoaded = false;

  String? _lastLocation;

  /// Prevents scheduling multiple Home refreshes
  /// during the same frame.
  bool _homeRefreshScheduled = false;

  // static const _tabs = [
  //   // INDEX 0
  //   (path: AppRouter.home, icon: Icons.home_rounded, label: 'Home'),

  //   // INDEX 1
  //   (
  //     path: AppRouter.followup,
  //     icon: Icons.assignment_rounded,
  //     label: 'Follow up',
  //   ),

  //   (
  //     path: AppRouter.reportPage,
  //     icon: Icons.bar_chart_rounded,
  //     label: 'Report',
  //   ),

  //   (
  //     path: AppRouter.products,
  //     icon: Icons.inventory_2_rounded,
  //     label: 'Products',
  //   ),
  // ];


  static const _tabs = [

  // INDEX 0
  (
    path: AppRouter.home,
    icon: Icons.home_rounded,
    label: 'Home',
  ),

  // INDEX 1
  (
    path: AppRouter.followup,
    icon: Icons.assignment_rounded,
    label: 'Follow up',
  ),

  // INDEX 2
  (
    path: AppRouter.reportPage,
    icon: Icons.bar_chart_rounded,
    label: 'Report',
  ),

  // INDEX 3
  (
    path: AppRouter.products,
    icon: Icons.inventory_2_rounded,
    label: 'Products',
  ),

  // NEW: INDEX 4
  (
    path: AppRouter.ai,
    icon: Icons.auto_awesome_rounded,
    label: 'AI Assistant',
  ),
];



  // NEW
void toggleDesktopSidebar() {

  if (MediaQuery.sizeOf(context).width < 900) {

    final scaffold = _desktopScaffoldKey.currentState;

    if (scaffold?.isDrawerOpen == true) {
      scaffold?.closeDrawer();
    } else {
      scaffold?.openDrawer();
    }

    return;
  }

  setState(() {
    _desktopSidebarCollapsed =
        !_desktopSidebarCollapsed;
  });
}

// NEW
Future<void> _openDesktopFertilizer() async {

  await initFertilizerDi();

  if (!mounted) return;

  context.push(
    AppRouter.fertilizerCalculator,
  );
}

// NEW
Future<void> _desktopLogout() async {

  final confirmed = await showDialog<bool>(
    context: context,

    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Logout'),

        content: const Text(
          'Are you sure you want to logout?',
        ),

        actions: [

          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },

            child: const Text('CANCEL'),
          ),

          ElevatedButton(
            style: DesktopTheme.primaryButtonStyle,

            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },

            child: const Text('LOGOUT'),
          ),
        ],
      );
    },
  );

  if (confirmed != true || !mounted) return;

  try {

    await _authProvider.logout();

    if (!mounted) return;

    context.go(AppRouter.login);

  } catch (e) {

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to logout. Please try again.'),
      ),
    );
  }
}


// ============================================================
// NEW: DESKTOP NAVIGATION SIDEBAR
// ============================================================

Widget _buildDesktopSidebar({
  required bool collapsed,
  bool drawer = false,
}) {

  void navigate(VoidCallback action) {

    if (drawer) {
      _desktopScaffoldKey.currentState?.closeDrawer();
    }

    action();
  }

  return DesktopNavigationSidebar(

    collapsed: collapsed,

    selectedIndex:
        widget.navigationShell.currentIndex,

    isLoggedIn: _userId > 0,

    username: _username,

    // ================================================
    // EXISTING NAVIGATION BRANCHES
    // ================================================

    onTabSelected: (branchIndex) {

      final position =
          _visibleTabIndices.indexOf(branchIndex);

      if (position < 0) return;

      navigate(() {
        _onTabTapped(position);
      });
    },

    // AI ASSISTANT
    onAiTap: () {
      navigate(() {
        _onAiTapped();
      });
    },

    // SIDEBAR COLLAPSE
    onToggle: toggleDesktopSidebar,

    // PROFILE
    onProfile: () {
      navigate(() {
        context.push(AppRouter.profile);
      });
    },

    // LOGIN
    onLogin: () {
      navigate(() {
        context.push(AppRouter.login);
      });
    },

    // LOGOUT
    onLogout: () {
      navigate(() {
        _desktopLogout();
      });
    },

    // FERTILIZER
    onFertilizer: () {
      navigate(() {
        _openDesktopFertilizer();
      });
    },
  );
}




  // @override
  // void initState() {
  //   super.initState();
  //   _authProvider = sl<AuthProvider>();
  //   _authProvider.addListener(_onAuthChanged);

  //   WidgetsBinding.instance.addPostFrameCallback((_) async {
  //     if (!mounted) return;

  //     await _refreshHome();
  //   });
  // }

  @override
  void initState() {
    super.initState();

    // NEW: APPLICATION LIFECYCLE OBSERVER
    WidgetsBinding.instance.addObserver(this);
    _sessionCheckTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        unawaited(_checkStoredSession());
      }
    });

    _authProvider = sl<AuthProvider>();

    _authProvider.addListener(_onAuthChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      await _refreshHome();
    });
  }

  // NEW: CHECK AUTO LOGOUT WHEN APP RESUMES

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.resumed) {
      if (!mounted || _isAutoLoggingOut) {
        return;
      }

      debugPrint('APP RESUMED: CHECK AUTO LOGOUT');

      _refreshHome();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final delegate = GoRouter.of(context).routerDelegate;
    if (identical(_routerDelegate, delegate)) return;

    _routerDelegate?.removeListener(_checkHomeNavigation);
    _routerDelegate = delegate;
    _lastLocation = delegate.state.uri.path;
    delegate.addListener(_checkHomeNavigation);
  }

  // void _onAuthChanged() {
  //   if (!mounted || _authProvider.isChecking) return;
  //   _refreshHome();
  // }

  void _onAuthChanged() {
    if (!mounted || _authProvider.isChecking || _isAutoLoggingOut) {
      return;
    }

    _authGeneration++; // NEW: invalidate old in-flight checks
    _refreshHome();
  }

  // @override
  // void dispose() {
  //   _authProvider.removeListener(_onAuthChanged);
  //   _routerDelegate?.removeListener(_checkHomeNavigation);
  //   super.dispose();
  // }

  @override
  void dispose() {
    // NEW
    _sessionCheckTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);

    _authProvider.removeListener(_onAuthChanged);

    _routerDelegate?.removeListener(_checkHomeNavigation);

    super.dispose();
  }

  Future<void> refreshHome() async {
    if (!mounted) return;

    await _refreshHome();
  }

  void _checkHomeNavigation() {
    final delegate = _routerDelegate;
    if (!mounted || delegate == null || delegate.currentConfiguration.isEmpty) {
      return;
    }

    // The top route includes pushed screens above the bottom navigation.
    final location = delegate.state.uri.path;

    if (_lastLocation == location) {
      return;
    }

    final previousLocation = _lastLocation;

    _lastLocation = location;

    debugPrint('======================================');
    debugPrint('ROUTE CHANGED');
    debugPrint('FROM : $previousLocation');
    debugPrint('TO   : $location');
    debugPrint('TAB  : ${widget.navigationShell.currentIndex}');
    debugPrint('======================================');

    final bool isHomeRoute =
        location == AppRouter.home || location == '${AppRouter.home}/';

    if (!isHomeRoute) {
      return;
    }

    if (previousLocation == null) {
      debugPrint('HOME INITIAL ROUTE -> initState handles refresh');

      return;
    }

    _scheduleHomeRefresh(reason: 'RETURNED TO HOME FROM $previousLocation');
  }

  void _scheduleHomeRefresh({required String reason}) {
    if (_homeRefreshScheduled) {
      debugPrint('HOME REFRESH ALREADY SCHEDULED -> SKIPPING');

      return;
    }

    _homeRefreshScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _homeRefreshScheduled = false;

      if (!mounted ||
          (_lastLocation != AppRouter.home &&
              _lastLocation != '${AppRouter.home}/')) {
        return;
      }
      await _refreshHome();
    });
  }

  // Future<void> _refreshHome() async {
  //   try {
  //     final userData = await SecureStorage.instance.getUserData();

  //     final userId = int.tryParse(userData?['user_id']?.toString() ?? '') ?? 0;

  //     final storedUserName = userData?['user_name']?.toString() ?? '';

  //     final userName = storedUserName.trim().isEmpty ? 'user' : storedUserName;

  //     if (!mounted) return;

  //     setState(() {
  //       _userId = userId;
  //       _username = userName;
  //       _isUserLoaded = true;
  //     });

  //     // Refresh the retained Home widget's user data and employee status too.
  //     TabRefresh.home.refresh();

  //     final String loginStatus = userId == 0 ? '0' : '1';

  //     if (!mounted) return;

  //     debugPrint('CALLING MENU API');

  //     context.read<HomeBloc>().add(GetMenuEvent(userId, loginStatus));

  //     if (userId == 0) {
  //       return;
  //     }

  //     final now = DateTime.now();

  //     final startDate = DateTime(now.year, now.month - 1, now.day);

  //     final searchFromDate = DateFormat('yyyy-MM-dd').format(startDate);

  //     final searchToDate = DateFormat('yyyy-MM-dd').format(now);

  //     if (!mounted) return;

  //     debugPrint('CALLING HOME VISIT API');

  //     context.read<HomeBloc>().add(GetHomeVisitEvent(userId.toString()));

  //     context.read<QuickAcessBloc>().add(PunchStatEvent(userId));

  //     context.read<HomeBloc>().add(
  //       VisitGraphCountEvent(userId, searchFromDate, searchToDate),
  //     );

  //     context.read<HomeBloc>().add(
  //       GetInpunchPendingEvent(userId: userId.toString()),
  //     );
  //   } catch (e, stackTrace) {
  //     if (mounted) {
  //       setState(() {
  //         _userId = 0;
  //         _username = 'user';
  //         _isUserLoaded = true;
  //       });
  //     }
  //   }
  // }

  Future<bool> _checkStoredSession() async {
    if (!mounted || _isAutoLoggingOut) return true;
    if (!_authProvider.isLoggedIn || _authProvider.isChecking) return false;

    final generation = _authGeneration;
    try {
      final user = await SecureStorage.instance.getUserData();
      if (!mounted || generation != _authGeneration) return true;

      return await _checkAutoLogout(
        user?['user_id']?.toString().trim() ?? '',
        user?['session_id']?.toString(),
        generation,
        loginFcmToken: user?['login_fcm_token']?.toString(),
      );
    } catch (error) {
      debugPrint(
        'Unable to read the session for auto logout: ${error.runtimeType}',
      );
      return false;
    }
  }

  Future<bool> _checkAutoLogout(
    String userId,
    String? sessionId,
    int generation, {
    String? loginFcmToken,
  }) async {
    if (!mounted || _isAutoLoggingOut) return true;
    if (userId.isEmpty || userId == '0') return false;

    final pending = _sessionCheck;
    if (pending != null) return pending;

    final check = _runAutoLogoutCheck(
      userId,
      sessionId,
      generation,
      loginFcmToken: loginFcmToken,
    );
    _sessionCheck = check;
    try {
      return await check;
    } finally {
      _sessionCheck = null;
    }
  }

  Future<bool> _runAutoLogoutCheck(
    String userId,
    String? sessionId,
    int generation, {
    String? loginFcmToken,
  }) async {
    try {
      // CALL AUTO LOGOUT API

      final result = await _autoLogoutService.checkAutoLogout(
        userId: userId,
        sessionId: sessionId,
        loginFcmToken: loginFcmToken,
      );

      if (!mounted) return true;

      // CHECK AUTHENTICATION CHANGES

      if (generation != _authGeneration) {
        _refreshPending = true;

        return true;
      }

      // VALID SESSION

      if (result == AutoLogoutResult.valid) {
        debugPrint('AUTO LOGOUT: SESSION VALID');

        return false;
      }

      // NETWORK OR API FAILURE

      if (result == AutoLogoutResult.unavailable) {
        debugPrint('AUTO LOGOUT: CHECK UNAVAILABLE');

        return false;
      }

      // VERIFY CURRENT USER

      final current = await SecureStorage.instance.getUserData();

      if (!mounted) return true;

      final currentUserId = current?['user_id']?.toString().trim() ?? '';

      final currentSessionId = current?['session_id']?.toString();

      // IMPORTANT:
      // DO NOT LOGOUT NEW USER USING OLD RESPONSE

      if (generation != _authGeneration ||
          currentUserId != userId ||
          currentSessionId != sessionId) {
        debugPrint('AUTO LOGOUT SKIPPED: USER CHANGED');

        _refreshPending = true;

        return true;
      }

      // AUTO LOGOUT START

      _isAutoLoggingOut = true;

      debugPrint('========== AUTO LOGOUT ==========');
      debugPrint('LOGOUT USER ID: $userId');

      await _authProvider.logout();

      if (!mounted) return true;

      // RESET USER DATA

      setState(() {
        _userId = 0;
        _username = 'user';
        _isUserLoaded = true;
      });

      _refreshPending = false;

      // NAVIGATE TO LOGIN

      context.go(AppRouter.login);

      debugPrint('AUTO LOGOUT SUCCESS');

      return true;
    } catch (e, stackTrace) {
      debugPrint('AUTO LOGOUT ERROR: $e');
      debugPrint('$stackTrace');

      if (_isAutoLoggingOut && mounted) {
        setState(() {
          _isUserLoaded = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to clear expired session. '
              'Please restart the application.',
            ),
          ),
        );

        return true;
      }

      return false;
    } finally {
      _isAutoLoggingOut = false;
    }
  }

  // UPDATED: serialize refreshes and check session before Home APIs.
  Future<void> _refreshHome() async {
    if (!mounted || _isAutoLoggingOut) return;
    if (_isRefreshingHome) {
      _refreshPending = true;
      return;
    }
    _isRefreshingHome = true;
    final generation = _authGeneration;
    try {
      final userData = await SecureStorage.instance.getUserData();

      final userId = int.tryParse(userData?['user_id']?.toString() ?? '') ?? 0;

      final storedUserName = userData?['user_name']?.toString() ?? '';

      final userName = storedUserName.trim().isEmpty ? 'user' : storedUserName;

      if (!mounted) return;

      // NEW: auto logout before authenticated Home APIs.
      final sessionId = userData?['session_id']?.toString();
      if (userId > 0 &&
          await _checkAutoLogout(
            userId.toString(),
            sessionId,
            generation,
            loginFcmToken: userData?['login_fcm_token']?.toString(),
          )) {
        return;
      }
      final latest = await SecureStorage.instance.getUserData();
      if (!mounted) return;
      if (generation != _authGeneration ||
          (int.tryParse(latest?['user_id']?.toString() ?? '') ?? 0) != userId ||
          latest?['session_id']?.toString() != sessionId) {
        _refreshPending = true;
        return;
      }

      setState(() {
        _userId = userId;
        _username = userName;
        _isUserLoaded = true;
      });

      // Refresh the retained Home widget's user data and employee status too.
      TabRefresh.home.refresh();

      final String loginStatus = userId == 0 ? '0' : '1';

      if (!mounted) return;

      debugPrint('CALLING MENU API');

      context.read<HomeBloc>().add(GetMenuEvent(userId, loginStatus));

      if (userId == 0) {
        return;
      }

      final now = DateTime.now();

      final startDate = DateTime(now.year, now.month - 1, now.day);

      final searchFromDate = DateFormat('yyyy-MM-dd').format(startDate);

      final searchToDate = DateFormat('yyyy-MM-dd').format(now);

      if (!mounted) return;

      debugPrint('CALLING HOME VISIT API');

      context.read<HomeBloc>().add(GetHomeVisitEvent(userId.toString()));

      context.read<QuickAcessBloc>().add(PunchStatEvent(userId));

      context.read<HomeBloc>().add(
        VisitGraphCountEvent(userId, searchFromDate, searchToDate),
      );

      context.read<HomeBloc>().add(
        GetInpunchPendingEvent(userId: userId.toString()),
      );
    } catch (e, stackTrace) {
      if (mounted) {
        setState(() {
          _userId = 0;
          _username = 'user';
          _isUserLoaded = true;
        });
      }
    } finally {
      _isRefreshingHome = false;
      final pending = _refreshPending;
      _refreshPending = false;
      if (mounted && pending && !_isAutoLoggingOut) {
        Future.microtask(() {
          if (mounted) _refreshHome();
        });
      }
    }
  }

  // Future<void> _onAiTapped() async {
  //   if (await _checkStoredSession() || !mounted) return;
  //   context.push(AppRouter.ai);
  // }



// UPDATED
Future<void> _onAiTapped() async {
  if (_userId <= 0) return;

  // WEB AND DESKTOP
  if (PlatformLayout.isDesktopLayout) {

    final index = _visibleTabIndices.indexOf(4);

    if (index >= 0) {
      await _onTabTapped(index);
    }

    return;
  }

  // EXISTING MOBILE FUNCTIONALITY
  if (await _checkStoredSession() || !mounted) {
    return;
  }

  context.push(AppRouter.ai);
}


  // Future<void> _onTabTapped(int index) async {
  //   final visibleTabIndices = _visibleTabIndices;
  //   if (index < 0 || index >= visibleTabIndices.length) {
  //     return;
  //   }

  //   final branchIndex = visibleTabIndices[index];
  //   if (branchIndex != 0 && await _checkStoredSession()) return;
  //   if (!mounted || _isAutoLoggingOut) return;

  //   final currentIndex = widget.navigationShell.currentIndex;
  //   // Refresh on every tap, including the active tab. Record the destination
  //   // first to avoid a duplicate Home refresh from the route listener.
  //   _lastLocation = _tabs[branchIndex].path;
  //   switch (branchIndex) {
  //     case 0:
  //       _refreshHome();
  //       break;
  //     case 1:
  //       TabRefresh.followup.refresh();
  //       break;
  //     case 2:
  //       TabRefresh.products.refresh();
  //       break;
  //   }

  //   debugPrint('======================================');
  //   debugPrint('BOTTOM NAVIGATION');
  //   debugPrint('CURRENT INDEX : $currentIndex');
  //   debugPrint('NEW INDEX     : $index');
  //   debugPrint('======================================');

  //   // ----------------------------------------------------------
  //   // CHANGE TAB
  //   // ----------------------------------------------------------

  //   widget.navigationShell.goBranch(
  //     branchIndex,
  //     initialLocation: branchIndex == currentIndex,
  //   );
  // }




Future<void> _onTabTapped(int index) async {

  final visibleTabIndices = _visibleTabIndices;

  if (index < 0 ||
      index >= visibleTabIndices.length) {
    return;
  }

  final branchIndex = visibleTabIndices[index];

  // EXISTING SESSION VALIDATION
  if (branchIndex != 0 &&
      await _checkStoredSession()) {
    return;
  }

  if (!mounted || _isAutoLoggingOut) {
    return;
  }

  // Verify permissions again after async session check.
  if (!_visibleTabIndices.contains(branchIndex)) {
    return;
  }

  final currentIndex =
      widget.navigationShell.currentIndex;

  _lastLocation = _tabs[branchIndex].path;

  switch (branchIndex) {

    // DASHBOARD
    case 0:
      _refreshHome();
      break;

    // FOLLOW-UP
    case 1:
      TabRefresh.followup.refresh();
      break;

    // REPORTS
    case 2:
      break;

    // UPDATED: PRODUCTS IS BRANCH 3
    case 3:
      TabRefresh.products.refresh();
      break;

    // NEW: AI ASSISTANT
    case 4:
      break;
  }

  debugPrint('======================================');
  debugPrint('NAVIGATION CHANGED');
  debugPrint('CURRENT BRANCH: $currentIndex');
  debugPrint('NEW BRANCH: $branchIndex');
  debugPrint('======================================');

  widget.navigationShell.goBranch(
    branchIndex,

    initialLocation: branchIndex == currentIndex,
  );
}



// // NEW START: DESKTOP SHELL

// Widget _buildDesktopShell() {
//   return LayoutBuilder(
//     builder: (context, constraints) {
//       final showSidebar = constraints.maxWidth >= 900;

//       return Scaffold(
//         key: _desktopScaffoldKey,

//         backgroundColor: DesktopTheme.background,

//         drawer: showSidebar
//             ? null
//             : Drawer(
//                 width: DesktopTheme.sidebarWidth,
//                 child: _buildDesktopSidebar(
//                   collapsed: false,
//                   drawer: true,
//                 ),
//               ),

//         body: Row(
//           crossAxisAlignment: CrossAxisAlignment.stretch,

//           children: [

//             // LEFT SIDEBAR
//             if (showSidebar)
//               _buildDesktopSidebar(
//                 collapsed: _desktopSidebarCollapsed,
//               ),

//             // RIGHT SIDE CONTENT
//             Expanded(
//               child: Column(
//                 children: [

//                   // MENU BUTTON FOR SMALL WEB SCREENS
//                   if (!showSidebar &&
//                       widget.navigationShell.currentIndex != 0)
//                     Material(
//                       color: Colors.white,
//                       child: SizedBox(
//                         height: 52,
//                         child: Row(
//                           children: [
//                             IconButton(
//                               onPressed: toggleDesktopSidebar,
//                               icon: const Icon(
//                                 Icons.menu_rounded,
//                               ),
//                             ),
//                             const Text(
//                               'SOLUFINE CRM',
//                               style: DesktopTheme.headerTitle,
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),

//                   Expanded(
//                     child: widget.navigationShell,
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),

//         // REMOVE MOBILE BOTTOM NAVIGATION
//         bottomNavigationBar: null,

//         floatingActionButton: null,
//       );
//     },
//   );
// }

// // NEW END




// ============================================================
// NEW: WEB AND DESKTOP NAVIGATION SHELL
// ============================================================

Widget _buildDesktopShell() {
  return LayoutBuilder(
    builder: (context, constraints) {

      final screenWidth = constraints.maxWidth;

      final showSidebar = screenWidth >= 900;

      return Scaffold(
        key: _desktopScaffoldKey,

        backgroundColor: DesktopTheme.background,

        // ====================================================
        // DRAWER FOR SMALL WEB SCREENS
        // ====================================================

        drawer: showSidebar

            ? null

            : Drawer(
                width: DesktopTheme.sidebarWidth,

                child: _buildDesktopSidebar(
                  collapsed: false,
                  drawer: true,
                ),
              ),

        // ====================================================
        // MAIN DESKTOP LAYOUT
        // ====================================================

        body: Row(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [

            // ================================================
            // LEFT NAVIGATION SIDEBAR
            // ================================================

            if (showSidebar)

              _buildDesktopSidebar(
                collapsed: _desktopSidebarCollapsed,
              ),

            // ================================================
            // RIGHT SIDE APPLICATION CONTENT
            // ================================================

            Expanded(
              child: Column(
                children: [

                  // NARROW SCREEN MENU BUTTON
                  if (!showSidebar &&
                      widget.navigationShell.currentIndex != 0)

                    Material(
                      color: Colors.white,

                      child: SizedBox(
                        height: 52,

                        child: Row(
                          children: [

                            IconButton(
                              onPressed: toggleDesktopSidebar,

                              icon: const Icon(
                                Icons.menu_rounded,
                              ),
                            ),

                            const Text(
                              'SOLUFINE CRM',

                              style: DesktopTheme.headerTitle,
                            ),
                          ],
                        ),
                      ),
                    ),

                  // ==========================================
                  // EXISTING DYNAMIC ROUTER CONTENT
                  // ==========================================

                  Expanded(
                    child: widget.navigationShell,
                  ),
                ],
              ),
            ),
          ],
        ),

        // ====================================================
        // IMPORTANT: REMOVE MOBILE NAVIGATION ON WEB
        // ====================================================

        bottomNavigationBar: null,

        floatingActionButton: null,
      );
    },
  );
}


  // ============================================================
  // BACK BUTTON
  // ============================================================

  Future<void> _handleBack() async {
    final currentIndex = widget.navigationShell.currentIndex;

    debugPrint('======================================');
    debugPrint('SYSTEM BACK');
    debugPrint('CURRENT TAB: $currentIndex');
    debugPrint('======================================');

    // ----------------------------------------------------------
    // NOT ON HOME TAB
    //
    // Go to Home and refresh.
    // ----------------------------------------------------------

    if (currentIndex != 0) {
      widget.navigationShell.goBranch(0, initialLocation: true);

      return;
    }

    // ----------------------------------------------------------
    // ALREADY ON HOME
    //
    // Show exit dialog.
    // ----------------------------------------------------------

    final shouldExit = await _showExitDialog();

    if (shouldExit) {
      SystemNavigator.pop();
    }
  }

  // ============================================================
  // EXIT DIALOG
  // ============================================================

  Future<bool> _showExitDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Exit'),
          content: const Text('Do you want to exit the app?'),
          actions: [
            // --------------------------------------------------
            // CANCEL
            // --------------------------------------------------
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('CANCEL'),
            ),

            // --------------------------------------------------
            // EXIT
            // --------------------------------------------------
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }



  // ============================================================
  // BUILD
  // ============================================================

//  @override
//   Widget build(BuildContext context) {
//     final colors = Theme.of(context).colorScheme;

//     final backgroundColor = context.appBackground;

//     final selectedColor = context.appPrimary;
//     final unselectedColor = context.appSubText;

//     // if (!_isUserLoaded) {
//     //   return Scaffold(
//     //     backgroundColor: backgroundColor,
//     //     body: const Center(child: CircularProgressIndicator()),
//     //   );
//     // }


//     if (!_isUserLoaded) {
//   return Scaffold(
//     backgroundColor: backgroundColor,
//     body: const Center(
//       child: CircularProgressIndicator(),
//     ),
//   );
// }

// // NEW START ====================================

// if (PlatformLayout.isDesktopLayout) {
//   debugPrint('NEW DESKTOP NAVIGATION LOADED');

//   return _buildDesktopShell();
// }

// // NEW END ======================================

//     final visibleTabIndices = _visibleTabIndices;

//     final selectedIndex = visibleTabIndices.indexOf(
//       widget.navigationShell.currentIndex,
//     );

//     return PopScope(
//       canPop: false,
//       onPopInvokedWithResult: (bool didPop, Object? result) async {
//         if (didPop) return;
//         await _handleBack();
//       },
//       child: Scaffold(
//         backgroundColor: backgroundColor,
//         body: widget.navigationShell,

//         bottomNavigationBar: ColoredBox(
//           color: backgroundColor,
//           child: SafeArea(
//             top: false,
//             child: Padding(
//               padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
//               child: LayoutBuilder(
//                 builder: (context, constraints) {
//                   final showAi = _userId > 0;
//                   final aiGap = showAi ? 64.0 : 0.0;
//                   final active = selectedIndex < 0 ? 0 : selectedIndex;

//                   final tabWidth =
//                       (constraints.maxWidth - aiGap) / visibleTabIndices.length;

//                   return TweenAnimationBuilder<double>(
//                     tween: Tween<double>(
//                       begin: active.toDouble(),
//                       end: active.toDouble(),
//                     ),
//                     duration: const Duration(milliseconds: 260),
//                     curve: Curves.easeOutCubic,
//                     builder: (context, animatedIndex, child) {
//                       final middle = visibleTabIndices.length ~/ 2;

//                       final center = selectedIndex < 0
//                           ? constraints.maxWidth / 2
//                           : tabWidth * (animatedIndex + 0.5) +
//                                 (animatedIndex >= middle ? aiGap : 0);

//                       return SizedBox(
//                         height: 82,
//                         child: Stack(
//                           clipBehavior: Clip.none,
//                           children: [
//                             Positioned.fill(
//                               child: CustomPaint(
//                                 painter: _CurvedNavigationPainter(
//                                   center,
//                                   backgroundColor: context.appCard,
//                                   borderColor: context.appBorder,
//                                   shadowColor: Theme.of(
//                                     context,
//                                   ).colorScheme.shadow.withValues(alpha: 0.15),
//                                 ),
//                               ),
//                             ),

//                             // =====================================
//                             // NAVIGATION TABS
//                             // =====================================
//                             Positioned(
//                               top: 28,
//                               left: 0,
//                               right: 0,
//                               height: 48,
//                               child: Row(
//                                 children: List.generate(
//                                   visibleTabIndices.length + (showAi ? 1 : 0),
//                                   (slot) {
//                                     if (showAi && slot == middle) {
//                                       return const SizedBox(width: 64);
//                                     }

//                                     final position = showAi && slot > middle
//                                         ? slot - 1
//                                         : slot;

//                                     final tab =
//                                         _tabs[visibleTabIndices[position]];

//                                     final selected = position == selectedIndex;

//                                     final itemColor = selected
//                                         ? selectedColor
//                                         : unselectedColor;

//                                     return Expanded(
//                                       child: Semantics(
//                                         label: tab.label,
//                                         button: true,
//                                         selected: selected,
//                                         child: Tooltip(
//                                           message: tab.label,
//                                           child: Material(
//                                             color: Colors.transparent,
//                                             child: InkResponse(
//                                               onTap: () =>
//                                                   _onTabTapped(position),
//                                               radius: 24,
//                                               child: SizedBox.expand(
//                                                 child: Center(
//                                                   child: ExcludeSemantics(
//                                                     child: Column(
//                                                       mainAxisSize:
//                                                           MainAxisSize.min,
//                                                       mainAxisAlignment:
//                                                           MainAxisAlignment
//                                                               .center,
//                                                       children: [
//                                                         Icon(
//                                                           tab.icon,
//                                                           size: 25,
//                                                           color: itemColor,
//                                                         ),
//                                                         const SizedBox(
//                                                           height: 4,
//                                                         ),
//                                                         Text(
//                                                           tab.label,
//                                                           maxLines: 1,
//                                                           overflow: TextOverflow
//                                                               .ellipsis,
//                                                           style: TextStyle(
//                                                             color: itemColor,
//                                                             fontSize: 11,
//                                                             height: 1.1,
//                                                             fontWeight: selected
//                                                                 ? FontWeight
//                                                                       .w700
//                                                                 : FontWeight
//                                                                       .w500,
//                                                           ),
//                                                         ),
//                                                       ],
//                                                     ),
//                                                   ),
//                                                 ),
//                                               ),
//                                             ),
//                                           ),
//                                         ),
//                                       ),
//                                     );
//                                   },
//                                 ),
//                               ),
//                             ),

//                             // =====================================
//                             // AI ASSISTANT BUTTON
//                             // =====================================
//                             if (showAi)
//                               Positioned(
//                                 top: 0,
//                                 left: (constraints.maxWidth - 56) / 2,
//                                 width: 56,
//                                 height: 56,
//                                 child: Semantics(
//                                   label: 'AI assistant',
//                                   button: true,
//                                   selected: selectedIndex < 0,
//                                   child: Tooltip(
//                                     message: 'AI assistant',
//                                     child: GestureDetector(
//                                       onTap: _onAiTapped,
//                                       child: Container(
//                                         decoration: BoxDecoration(
//                                           shape: BoxShape.circle,

//                                           color: colors.surface,

//                                           border: Border.all(
//                                             color: selectedColor,
//                                             width: 2,
//                                           ),

//                                           boxShadow: [
//                                             BoxShadow(
//                                               color: selectedColor.withValues(
//                                                 alpha: 0.20,
//                                               ),
//                                               blurRadius: 8,
//                                               offset: const Offset(0, 3),
//                                             ),
//                                           ],
//                                         ),

//                                         child:
//                                             // Image.asset(
//                                             //   'assets/icons/ai.png',
//                                             //   width: 20,
//                                             //   color: selectedColor,
//                                             // ),
//                                             Icon(
//                                               Icons.auto_awesome_rounded,
//                                               color: selectedColor,
//                                               size: 28,
//                                             ),
//                                       ),
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                           ],
//                         ),
//                       );
//                     },
//                   );
//                 },
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }

  
  
  
  
  
@override
Widget build(BuildContext context) {
  final colors = Theme.of(context).colorScheme;

  final backgroundColor = context.appBackground;

  final selectedColor = context.appPrimary;
  final unselectedColor = context.appSubText;

  // ==========================================================
  // WAIT FOR USER DATA
  // ==========================================================

  if (!_isUserLoaded) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  // ==========================================================
  // NEW START: WEB AND DESKTOP NAVIGATION
  // ==========================================================

  if (PlatformLayout.isDesktopLayout) {
    debugPrint('NEW DESKTOP NAVIGATION LOADED');

    return _buildDesktopShell();
  }

  // ==========================================================
  // NEW END: WEB AND DESKTOP NAVIGATION
  // ==========================================================

  final visibleTabIndices = _visibleTabIndices;

  final selectedIndex = visibleTabIndices.indexOf(
    widget.navigationShell.currentIndex,
  );

  // ==========================================================
  // EXISTING ANDROID AND IOS NAVIGATION
  // ==========================================================

  return PopScope(
    canPop: false,

    onPopInvokedWithResult: (
      bool didPop,
      Object? result,
    ) async {
      if (didPop) return;

      await _handleBack();
    },

    child: Scaffold(
      backgroundColor: backgroundColor,

      // EXISTING ROUTER CONTENT
      body: widget.navigationShell,

      // ======================================================
      // MOBILE BOTTOM NAVIGATION
      // ======================================================

      bottomNavigationBar: ColoredBox(
        color: backgroundColor,

        child: SafeArea(
          top: false,

          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              16,
              0,
              16,
              8,
            ),

            child: LayoutBuilder(
              builder: (context, constraints) {

                final showAi = _userId > 0;

                final aiGap = showAi ? 64.0 : 0.0;

                final active =
                    selectedIndex < 0 ? 0 : selectedIndex;

                final tabWidth =
                    (constraints.maxWidth - aiGap) /
                        visibleTabIndices.length;

                return TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: active.toDouble(),
                    end: active.toDouble(),
                  ),

                  duration: const Duration(
                    milliseconds: 260,
                  ),

                  curve: Curves.easeOutCubic,

                  builder: (
                    context,
                    animatedIndex,
                    child,
                  ) {

                    final middle =
                        visibleTabIndices.length ~/ 2;

                    final center = selectedIndex < 0

                        ? constraints.maxWidth / 2

                        : tabWidth * (animatedIndex + 0.5) +
                            (animatedIndex >= middle
                                ? aiGap
                                : 0);

                    return SizedBox(
                      height: 82,

                      child: Stack(
                        clipBehavior: Clip.none,

                        children: [

                          // ==================================
                          // CURVED NAVIGATION BACKGROUND
                          // ==================================

                          Positioned.fill(
                            child: CustomPaint(
                              painter: _CurvedNavigationPainter(
                                center,

                                backgroundColor:
                                    context.appCard,

                                borderColor:
                                    context.appBorder,

                                shadowColor: Theme.of(
                                  context,
                                ).colorScheme.shadow.withValues(
                                  alpha: 0.15,
                                ),
                              ),
                            ),
                          ),

                          // ==================================
                          // MOBILE NAVIGATION TABS
                          // ==================================

                          Positioned(
                            top: 28,
                            left: 0,
                            right: 0,
                            height: 48,

                            child: Row(
                              children: List.generate(

                                visibleTabIndices.length +
                                    (showAi ? 1 : 0),

                                (slot) {

                                  // AI BUTTON CENTER GAP
                                  if (showAi &&
                                      slot == middle) {
                                    return const SizedBox(
                                      width: 64,
                                    );
                                  }

                                  final position =
                                      showAi && slot > middle

                                          ? slot - 1

                                          : slot;

                                  final tab = _tabs[
                                      visibleTabIndices[
                                          position]];

                                  final selected =
                                      position == selectedIndex;

                                  final itemColor = selected

                                      ? selectedColor

                                      : unselectedColor;

                                  return Expanded(
                                    child: Semantics(
                                      label: tab.label,

                                      button: true,

                                      selected: selected,

                                      child: Tooltip(
                                        message: tab.label,

                                        child: Material(
                                          color:
                                              Colors.transparent,

                                          child: InkResponse(

                                            onTap: () =>
                                                _onTabTapped(
                                              position,
                                            ),

                                            radius: 24,

                                            child: SizedBox.expand(
                                              child: Center(
                                                child:
                                                    ExcludeSemantics(

                                                  child: Column(
                                                    mainAxisSize:
                                                        MainAxisSize
                                                            .min,

                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,

                                                    children: [

                                                      // TAB ICON
                                                      Icon(
                                                        tab.icon,

                                                        size: 25,

                                                        color:
                                                            itemColor,
                                                      ),

                                                      const SizedBox(
                                                        height: 4,
                                                      ),

                                                      // TAB LABEL
                                                      Text(
                                                        tab.label,

                                                        maxLines: 1,

                                                        overflow:
                                                            TextOverflow
                                                                .ellipsis,

                                                        style: TextStyle(
                                                          color:
                                                              itemColor,

                                                          fontSize: 11,

                                                          height: 1.1,

                                                          fontWeight:
                                                              selected

                                                                  ? FontWeight
                                                                      .w700

                                                                  : FontWeight
                                                                      .w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),

                          // ==================================
                          // EXISTING MOBILE AI BUTTON
                          // ==================================

                          if (showAi)
                            Positioned(
                              top: 0,

                              left:
                                  (constraints.maxWidth - 56) /
                                      2,

                              width: 56,

                              height: 56,

                              child: Semantics(
                                label: 'AI assistant',

                                button: true,

                                selected: selectedIndex < 0,

                                child: Tooltip(
                                  message: 'AI assistant',

                                  child: GestureDetector(

                                    onTap: _onAiTapped,

                                    child: Container(
                                      decoration: BoxDecoration(

                                        shape: BoxShape.circle,

                                        color: colors.surface,

                                        border: Border.all(
                                          color: selectedColor,
                                          width: 2,
                                        ),

                                        boxShadow: [
                                          BoxShadow(
                                            color: selectedColor
                                                .withValues(
                                              alpha: 0.20,
                                            ),

                                            blurRadius: 8,

                                            offset: const Offset(
                                              0,
                                              3,
                                            ),
                                          ),
                                        ],
                                      ),

                                      child: Icon(
                                        Icons.auto_awesome_rounded,

                                        color: selectedColor,

                                        size: 28,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

  
  
  
  /*
  @override
  Widget build(BuildContext context) {
    // ==========================================================
    // WAIT FOR USER DATA
    // ==========================================================

    if (!_isUserLoaded) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundColor,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // ==========================================================
    // HOME SHELL
    // ==========================================================

    final visibleTabIndices = _visibleTabIndices;
    final selectedIndex = visibleTabIndices.indexOf(
      widget.navigationShell.currentIndex,
    );

    return PopScope(
      canPop: false,

      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) return;

        await _handleBack();
      },

      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,

        // ======================================================
        // ROUTER CONTENT
        // ======================================================
        body: widget.navigationShell,

        // ======================================================
        // BOTTOM NAVIGATION
        // ======================================================
        bottomNavigationBar: ColoredBox(
          color: AppColors.backgroundColor,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final showAi = _userId > 0;
                  final aiGap = showAi ? 64.0 : 0.0;
                  final active = selectedIndex < 0 ? 0 : selectedIndex;
                  final tabWidth =
                      (constraints.maxWidth - aiGap) / visibleTabIndices.length;
                  return TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: active.toDouble(),
                      end: active.toDouble(),
                    ),
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    builder: (context, animatedIndex, child) {
                      final middle = visibleTabIndices.length ~/ 2;
                      final center = selectedIndex < 0
                          ? constraints.maxWidth / 2
                          : tabWidth * (animatedIndex + 0.5) +
                                (animatedIndex >= middle ? aiGap : 0);
                      return SizedBox(
                        height: 82,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _CurvedNavigationPainter(center),
                              ),
                            ),
                            Positioned(
                              top: 28,
                              left: 0,
                              right: 0,
                              height: 48,
                              child: Row(
                                children: List.generate(
                                  visibleTabIndices.length + (showAi ? 1 : 0),
                                  (slot) {
                                    if (showAi && slot == middle) {
                                      return const SizedBox(width: 64);
                                    }
                                    final position = showAi && slot > middle
                                        ? slot - 1
                                        : slot;
                                    final tab =
                                        _tabs[visibleTabIndices[position]];
                                    final selected = position == selectedIndex;
                                    return Expanded(
                                      child: Semantics(
                                        label: tab.label,
                                        button: true,
                                        selected: selected,
                                        child: Tooltip(
                                          message: tab.label,
                                          child: Material(
                                            color: Colors.transparent,
                                            child: InkResponse(
                                              onTap: () =>
                                                  _onTabTapped(position),
                                              radius: 24,
                                              child: SizedBox.expand(
                                                child: Center(
                                                  child: ExcludeSemantics(
                                                    child: Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Opacity(
                                                          opacity: 1,
                                                          child: Icon(
                                                            tab.icon,
                                                            size: 25,
                                                            color: AppColors
                                                                .textGrey,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Text(
                                                          tab.label,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            color: selected
                                                                ? AppColors
                                                                      .primaryGreen
                                                                : AppColors
                                                                      .textGrey,
                                                            fontSize: 11,
                                                            height: 1.1,
                                                            fontWeight: selected
                                                                ? FontWeight
                                                                      .w700
                                                                : FontWeight
                                                                      .w500,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            if (showAi)
                              Positioned(
                                top: 0,
                                left: (constraints.maxWidth - 56) / 2,
                                width: 56,
                                height: 56,
                                child: Semantics(
                                  label: 'AI assistant',
                                  button: true,
                                  selected: selectedIndex < 0,
                                  child: Tooltip(
                                    message: 'AI assistant',
                                    child: GestureDetector(
                                      onTap: _onAiTapped,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: const Color(0xFFE8F5EC),
                                          border: Border.all(
                                            color: AppColors.primaryGreen,
                                            width: 2,
                                          ),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Color(0x33178A45),
                                              blurRadius: 8,
                                              offset: Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.auto_awesome_rounded,
                                          color: AppColors.primaryGreen,
                                          size: 28,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            // if (selectedIndex >= 0)
                            //   Positioned(
                            //     top: 4,
                            //     left: center - 24,
                            //     width: 48,
                            //     height: 48,
                            //     child: ExcludeSemantics(
                            //       child: Tooltip(
                            //         message:
                            //             _tabs[visibleTabIndices[active]].label,
                            //         child: Material(
                            //           color: const Color(0xFFE8F5EC),
                            //           elevation: 3,
                            //           shadowColor: const Color(0x33178A45),
                            //           shape: const CircleBorder(
                            //             side: BorderSide(
                            //               color: AppColors.primaryGreen,
                            //               width: 1.5,
                            //             ),
                            //           ),
                            //           clipBehavior: Clip.antiAlias,
                            //           child: InkWell(
                            //             customBorder: const CircleBorder(),
                            //             onTap: () => _onTabTapped(active),
                            //             child: Icon(
                            //               _tabs[visibleTabIndices[active]].icon,
                            //               color: AppColors.primaryGreen,
                            //               size: 25,
                            //             ),
                            //           ),
                            //         ),
                            //       ),
                            //     ),
                            //   ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }



  */
}

class _CurvedNavigationPainter extends CustomPainter {
  final double selectedCenter;

  // Dynamic theme colors
  final Color backgroundColor;
  final Color borderColor;
  final Color shadowColor;

  const _CurvedNavigationPainter(
    this.selectedCenter, {
    required this.backgroundColor,
    required this.borderColor,
    required this.shadowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // =========================================================
    // ORIGINAL NAVIGATION SHAPE
    // =========================================================

    final surface = Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(0, 28, size.width, size.height),
          topLeft: const Radius.circular(10),
          topRight: const Radius.circular(10),
          bottomLeft: const Radius.circular(22),
          bottomRight: const Radius.circular(22),
        ),
      );

    // =========================================================
    // CENTER NOTCH
    // =========================================================

    final notch = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(selectedCenter, 28), radius: 30),
      );

    final bar = Path.combine(PathOperation.difference, surface, notch);

    // =========================================================
    // DYNAMIC SHADOW
    // =========================================================

    canvas.drawShadow(bar, shadowColor, 3, false);

    // =========================================================
    // DYNAMIC BACKGROUND
    // =========================================================

    canvas.drawPath(
      bar,
      Paint()
        ..color = backgroundColor
        ..style = PaintingStyle.fill,
    );

    // =========================================================
    // DYNAMIC BORDER
    // =========================================================

    canvas.drawPath(
      bar,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _CurvedNavigationPainter oldDelegate) {
    return oldDelegate.selectedCenter != selectedCenter ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.shadowColor != shadowColor;
  }
}
