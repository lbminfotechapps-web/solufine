import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../home_bloc/home_bloc.dart';
import '../home_bloc/home_state.dart';

import '../quick_aceess_bloc/quick_acess_bloc.dart';
import '../quick_aceess_bloc/quick_access_state.dart';

import '../widgets/quick_action.dart';
import '../widgets/visit_overview.dart';
import '../widgets/employee_month_marquee.dart';

import 'package:solufine/features/weather/homeforecastcard.dart';

import 'desktop_stat_card.dart';
// UPDATED: Sidebar is owned by HomeShell.
import 'package:solufine/core/utility/widgets/bottom_navigation.dart';
import 'desktop_dashboard_header.dart';

// ============================================================
// NEW: MODERN DESKTOP COMPONENTS
// ============================================================

import 'desktop_theme.dart';
import 'desktop_employee_banner.dart';
import 'desktop_visit_statistics.dart';

// ============================================================
// DESKTOP HOME LAYOUT
// ============================================================

class DesktopHomeLayout extends StatefulWidget {
  final String username;
  final String? userId;

  final VoidCallback onLogin;
  final VoidCallback onLogout;
  final VoidCallback onProfile;
  final VoidCallback onFertilizer;
  final VoidCallback onRankingTap;
  final VoidCallback onPendingTap;

  const DesktopHomeLayout({
    super.key,
    required this.username,
    required this.userId,
    required this.onLogin,
    required this.onLogout,
    required this.onProfile,
    required this.onFertilizer,
    required this.onRankingTap,
    required this.onPendingTap,
  });

  @override
  State<DesktopHomeLayout> createState() =>
      _DesktopHomeLayoutState();
}

// ============================================================
// DESKTOP HOME STATE
// ============================================================

class _DesktopHomeLayoutState
    extends State<DesktopHomeLayout> {

  final GlobalKey _dashboardKey = GlobalKey();

  final GlobalKey _reportsKey = GlobalKey();

  final GlobalKey _quickAccessKey = GlobalKey();

  // NEW: Desktop scroll controller
  final ScrollController _scrollController =
      ScrollController();

  bool get isLoggedIn =>
      widget.userId != null &&
      widget.userId != '0';

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // ==========================================================
  // UPDATED: DASHBOARD CONTENT ONLY — HomeShell owns sidebar.
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        return Scaffold(
          backgroundColor: DesktopTheme.background,
          body: Column(
            children: [
              DesktopDashboardHeader(
                username: widget.username,
                isLoggedIn: isLoggedIn,
                onMenuTap: () {
                  context.findAncestorStateOfType<HomeShellState>()
                      ?.toggleDesktopSidebar();
                },
                onProfile: widget.onProfile,
                onLogin: widget.onLogin,
              ),
              Expanded(
                child: Scrollbar(
                  controller: _scrollController,
                  thumbVisibility: width >= 900,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: EdgeInsets.all(
                      DesktopTheme.responsivePadding(width),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: DesktopTheme.maxContentWidth,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: _buildContent(),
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
  }

  // ==========================================================
  // MAIN DASHBOARD CONTENT
  // ==========================================================

  Widget _buildContent() {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {

        final data = state.data;

        final homeData = state.homedata;

        // ====================================================
        // EXISTING API DATA
        // ====================================================

        final punchTime =
            data?.inpunchTime ?? '';

        final location = [
          data?.city ?? '',
          data?.state ?? '',
        ].where(
          (e) => e.isNotEmpty,
        ).join(', ');

        final pendingCount =
            data?.pendingInpunchCount;

        final totalEmployees =
            data?.totalRecursiveEmployee;

        final isLoading =
            state.status == HomeStatus.loading;

        return Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [

            // ================================================
            // NEW: MODERN WELCOME SECTION
            // ================================================

            Container(
              key: _dashboardKey,

              child: _buildWelcomeSection(),
            ),

            const SizedBox(height: 20),

            // ================================================
            // INITIAL USER LOADING
            // ================================================

            if (widget.userId == null)

              const SizedBox(
                height: 250,

                child: Center(
                  child: CircularProgressIndicator(
                    color: DesktopTheme.primary,
                  ),
                ),
              )

            // ================================================
            // LOGGED IN EMPLOYEE DASHBOARD
            // ================================================

            else if (isLoggedIn) ...[

              // ==============================================
              // FOUR RESPONSIVE DASHBOARD STAT CARDS
              // ==============================================

              _responsiveCards([

                // ============================================
                // TODAY'S PUNCH
                // ============================================

                DesktopStatCard(
                  title: "Today's Punch",

                  value: punchTime.isEmpty
                      ? '--'
                      : punchTime,

                  subtitle: location.isEmpty
                      ? 'Attendance status'
                      : location,

                  icon: Icons.fingerprint_rounded,

                  color: DesktopTheme.primary,
                ),

                // ============================================
                // PENDING PUNCH
                // ============================================

                DesktopStatCard(
                  title: 'Pending Punch',

                  value: pendingCount == null ||
                          totalEmployees == null

                      ? '--'

                      : '$pendingCount / $totalEmployees',

                  subtitle: 'View pending employees',

                  icon: Icons.access_time_rounded,

                  color: DesktopTheme.warning,

                  onTap: data == null
                      ? null
                      : widget.onPendingTap,
                ),

                // ============================================
                // TODAY'S DEALER VISITS
                // ============================================

                DesktopStatCard(
                  title: 'Dealer Visits',

                  value:
                      homeData?.todayDealerCnt ?? '--',

                  subtitle: "Today's dealer activity",

                  icon: Icons.storefront_outlined,

                  color: DesktopTheme.info,
                ),

                // ============================================
                // TODAY'S FARMER VISITS
                // ============================================

                DesktopStatCard(
                  title: 'Farmer Visits',

                  value:
                      homeData?.todayFarmerCnt ?? '--',

                  subtitle: "Today's farmer activity",

                  icon: Icons.groups_outlined,

                  color: DesktopTheme.primary,
                ),
              ]),

              const SizedBox(
                height: DesktopTheme.cardSpacing,
              ),

              // ==============================================
              // // NEW: EMPLOYEE OF THE MONTH BANNER
              // // ==============================================

              // DesktopEmployeeBanner(
              //   onTap: widget.onRankingTap,

              //   title: 'Employee of the Month',

              //   subtitle:
              //       'View monthly performance rankings',

              //   // OPTIONAL:
              //   // Enable only after adding the image asset.
              //   //
              //   // backgroundAsset:
              //   //     'assets/images/desktop/employee_banner.webp',

              //   performanceContent: EmployeeMonthMarquee(
              //     entries:
              //         state.monthlyPerformanceData
              //             ?.result ??
              //         const [],
              //   ),
              // ),

              // const SizedBox(
              //   height: DesktopTheme.cardSpacing,
              // ),

              // ==============================================
              // VISIT OVERVIEW AND VISIT STATISTICS
              // ==============================================

              Container(
                key: _reportsKey,

                child: LayoutBuilder(
                  builder: (context, constraints) {

                    final wide =
                        constraints.maxWidth >= 850;

                    // ========================================
                    // VISIT OVERVIEW
                    //
                    // Retain existing dayWise entity handling
                    // until DesktopVisitPoint mapping is known.
                    // ========================================

                    final chart = _panel(
                      title: 'Visit Overview',

                      icon: Icons.bar_chart_rounded,

                      subtitle:
                          'Dealer and farmer activity',

                      child: isLoading && homeData == null

                          ? const SizedBox(
                              height: 280,

                              child: Center(
                                child:
                                    CircularProgressIndicator(
                                  color:
                                      DesktopTheme.primary,
                                ),
                              ),
                            )

                          : homeData == null

                              ? _emptyState(
                                  icon: Icons.bar_chart,
                                  title:
                                      'Visit overview unavailable',
                                )

                              : VisitOverviewCard(
                                  dealerCount:
                                      homeData.totalDealerCount,

                                  farmerCount:
                                      homeData.totalFarmerCount,

                                  dayWise: homeData.dayWise,
                                ),
                    );

                    // ========================================
                    // NEW: MODERN VISIT STATISTICS
                    // ========================================

                    final statistics =
                        DesktopVisitStatistics(

                      data: homeData,

                      isLoading:
                          isLoading && homeData == null,
                    );

                    // ========================================
                    // DESKTOP: SIDE BY SIDE
                    // ========================================

                    if (wide) {

                      return Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [

                          Expanded(
                            flex: 6,
                            child: chart,
                          ),

                          const SizedBox(
                            width:
                                DesktopTheme.cardSpacing,
                          ),

                          Expanded(
                            flex: 5,
                            child: statistics,
                          ),
                        ],
                      );
                    }

                    // ========================================
                    // NARROW WEB: VERTICAL LAYOUT
                    // ========================================

                    return Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.stretch,

                      children: [

                        chart,

                        const SizedBox(
                          height:
                              DesktopTheme.cardSpacing,
                        ),

                        statistics,
                      ],
                    );
                  },
                ),
              ),

              const SizedBox(
                height: DesktopTheme.cardSpacing,
              ),
            ],

            // ================================================
            // QUICK ACCESS SECTION
            // ================================================

            if (widget.userId != null)

              Container(
                key: _quickAccessKey,

                child: _panel(

                  title: 'Quick Access',

                  icon: Icons.grid_view_rounded,

                  child: _buildQuickAccess(state),
                ),
              ),

            // ================================================
            // WEATHER SECTION
            // ================================================

            if (isLoggedIn) ...[

              const SizedBox(
                height: DesktopTheme.cardSpacing,
              ),

              _panel(
                title: 'Weather Forecast',

                icon: Icons.cloud_outlined,

                subtitle:
                    'Current weather conditions',

                child: const SizedBox(
                  height: 140,

                  child: HomeForecastCard(
                    compact: true,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),

            // ================================================
            // NEW: DASHBOARD FOOTER
            // ================================================

            _buildFooter(),
          ],
        );
      },
    );
  }

  // ==========================================================
  // NEW: MODERN WELCOME SECTION
  // ==========================================================

  Widget _buildWelcomeSection() {

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(

        borderRadius: BorderRadius.circular(20),

        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,

          colors: [
            Color(0xFFF8FBF7),
            Color(0xFFE8F3E4),
            Color(0xFFDDEFD7),
          ],
        ),

        border: Border.all(
          color: Colors.white,
        ),

        boxShadow: DesktopTheme.cardShadow,
      ),

      child: LayoutBuilder(
        builder: (context, constraints) {

          final wide =
              constraints.maxWidth >= 600;

          final heading = Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            mainAxisSize: MainAxisSize.min,

            children: [

              // ============================================
              // SMALL BRAND LABEL
              // ============================================

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),

                decoration: BoxDecoration(
                  color: DesktopTheme.primary
                      .withValues(alpha: 0.08),

                  borderRadius:
                      BorderRadius.circular(20),
                ),

                child: const Text(
                  'SOLUFINE AGRITECH CRM',

                  style: TextStyle(
                    color: DesktopTheme.primaryDark,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ============================================
              // WELCOME TITLE
              // ============================================

              Text(
                isLoggedIn

                    ? 'Welcome back, ${widget.username}!'

                    : 'Welcome to Solufine!',

                style: DesktopTheme.pageTitle.copyWith(
                  fontSize: wide ? 28 : 22,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                'Here is your activity overview.',

                style: DesktopTheme.body.copyWith(
                  color: DesktopTheme.secondaryText,
                ),
              ),
            ],
          );

          final fertilizerButton =
              ElevatedButton.icon(

            onPressed: widget.onFertilizer,

            style: DesktopTheme.primaryButtonStyle,

            icon: const Icon(
              Icons.calculate_outlined,
              size: 20,
            ),

            label: const Text(
              'Fertilizer Calc',
            ),
          );

          // ================================================
          // WIDE DESKTOP LAYOUT
          // ================================================

          if (wide) {

            return Row(
              crossAxisAlignment:
                  CrossAxisAlignment.center,

              children: [

                Expanded(child: heading),

                const SizedBox(width: 16),

                fertilizerButton,
              ],
            );
          }

          // ================================================
          // NARROW WEB LAYOUT
          // ================================================

          return Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              heading,

              const SizedBox(height: 16),

              fertilizerButton,
            ],
          );
        },
      ),
    );
  }

  // ==========================================================
  // DESKTOP QUICK ACCESS
  // ==========================================================

  Widget _buildQuickAccess(HomeState state) {

    if (state.menus.isEmpty) {

      if (state.status == HomeStatus.loading) {

        return const SizedBox(
          height: 140,

          child: Center(
            child: CircularProgressIndicator(
              color: DesktopTheme.primary,
            ),
          ),
        );
      }

      return _emptyState(
        icon: Icons.apps_rounded,

        title: 'No activities available',

        subtitle:
            'Please check your connection or permissions.',
      );
    }

    return BlocBuilder<QuickAcessBloc, QuickAccessState>(
      builder: (context, quickAccessState) {

        return QuickAccessSection(

          // EXISTING API MENU DATA
          menus: state.menus,

          // EXISTING ATTENDANCE STATUS
          punchStat: quickAccessState.punchStat,

          // UPDATED: Enable new desktop menu design
          useDesktopLayout: true,
        );
      },
    );
  }

  // ==========================================================
  // RESPONSIVE STAT CARDS
  // ==========================================================

  Widget _responsiveCards(List<Widget> cards) {

    return LayoutBuilder(
      builder: (context, constraints) {

        final width = constraints.maxWidth;

        // UPDATED: Centralized responsive columns
        final columns =
            DesktopTheme.statColumns(width);

        const spacing = DesktopTheme.cardSpacing;

        final itemWidth =
            (width - spacing * (columns - 1)) /
                columns;

        return Wrap(
          spacing: spacing,

          runSpacing: spacing,

          children: [

            for (final card in cards)

              SizedBox(
                width: itemWidth,

                child: card,
              ),
          ],
        );
      },
    );
  }

  // ==========================================================
  // UPDATED: COMMON MODERN DASHBOARD PANEL
  // ==========================================================

  Widget _panel({
    required String title,

    required Widget child,

    IconData? icon,

    String? subtitle,
  }) {

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(
        DesktopTheme.cardPadding,
      ),

      // UPDATED: Common radius, border and shadows
      decoration: DesktopTheme.cardDecoration(),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.stretch,

        children: [

          // ================================================
          // PANEL HEADER
          // ================================================

          Row(
            children: [

              if (icon != null) ...[

                Container(
                  width: 42,
                  height: 42,

                  decoration: BoxDecoration(
                    color: DesktopTheme.primaryLight,

                    borderRadius:
                        BorderRadius.circular(12),
                  ),

                  child: Icon(
                    icon,
                    color: DesktopTheme.primary,
                    size: 24,
                  ),
                ),

                const SizedBox(width: 12),
              ],

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [

                    Text(
                      title,

                      style: DesktopTheme.sectionTitle,
                    ),

                    if (subtitle != null) ...[

                      const SizedBox(height: 4),

                      Text(
                        subtitle,

                        style: DesktopTheme.caption,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          child,
        ],
      ),
    );
  }

  // ==========================================================
  // NEW: COMMON EMPTY STATE
  // ==========================================================

  Widget _emptyState({
    required IconData icon,

    required String title,

    String? subtitle,
  }) {

    return Padding(
      padding: const EdgeInsets.all(24),

      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [

            Container(
              width: 58,
              height: 58,

              decoration: BoxDecoration(
                color: DesktopTheme.background,

                borderRadius:
                    BorderRadius.circular(16),
              ),

              child: Icon(
                icon,

                color: DesktopTheme.mutedText,

                size: 30,
              ),
            ),

            const SizedBox(height: 14),

            Text(
              title,

              textAlign: TextAlign.center,

              style: DesktopTheme.body.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),

            if (subtitle != null) ...[

              const SizedBox(height: 6),

              Text(
                subtitle,

                textAlign: TextAlign.center,

                style: DesktopTheme.caption,
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // NEW: DASHBOARD FOOTER
  // ==========================================================

  Widget _buildFooter() {

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 12,
      ),

      child: Wrap(
        alignment: WrapAlignment.spaceBetween,

        spacing: 12,

        runSpacing: 8,

        children: [

          Text(
            '© ${DateTime.now().year} Solufine CRM',

            style: DesktopTheme.caption,
          ),

          const Row(
            mainAxisSize: MainAxisSize.min,

            children: [

              Icon(
                Icons.eco_outlined,
                color: DesktopTheme.primary,
                size: 16,
              ),

              SizedBox(width: 6),

              Text(
                'Agritech Management System',

                style: DesktopTheme.caption,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
