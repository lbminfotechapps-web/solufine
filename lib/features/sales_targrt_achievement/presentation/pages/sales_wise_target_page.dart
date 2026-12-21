import '../widgets/sales_group_tile.dart';
import 'package:solufine/core/di/sales_target_di.dart';
import 'package:solufine/core/router/app_router.dart';
import 'package:solufine/core/secure_storage/secure_storage.dart';
import 'package:solufine/core/theme/app_theme_context.dart';
import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';
import 'package:solufine/core/utility/widgets/custom_loader.dart';
import 'package:solufine/features/sales_targrt_achievement/domain/entities/target_date_entity.dart';
import 'package:solufine/features/sales_targrt_achievement/presentation/bloc/sales_target_bloc.dart';
import 'package:solufine/features/sales_targrt_achievement/presentation/bloc/sales_target_event.dart';
import 'package:solufine/features/sales_targrt_achievement/presentation/bloc/sales_target_state.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class SalesWiseTargetPage extends StatefulWidget {
  const SalesWiseTargetPage({super.key});

  @override
  State<SalesWiseTargetPage> createState() => _SalesWiseTargetPageState();
}

class _SalesWiseTargetPageState extends State<SalesWiseTargetPage> {
  late final SalesTargetBloc bloc;
  late final SalesTargetBloc productGroupsBloc;

  String userId = '';

  Color get primaryGreen => context.primaryColor;

  Color get darkGreen => context.primaryColor;

  Color get background => context.backgroundColor;

  Color get pendingColor => context.appWarning;

  Color get achievedColor => context.appSuccess;
  String selectedTargetId = '';
  @override
  void initState() {
    super.initState();

    bloc = sl<SalesTargetBloc>();
    productGroupsBloc = sl<SalesTargetBloc>();

    _initialize();
  }

  // =========================================================
  // INITIALIZE
  // =========================================================

  Future<void> _initialize() async {
    try {
      final userData = await SecureStorage.instance.getUserData();

      if (!mounted) return;

      userId = userData?['user_id']?.toString() ?? '';

      debugPrint('SALES TARGET SCREEN USER ID: $userId');

      if (userId.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('User ID not found')));
        }

        return;
      }

      bloc.add(LoadTargetDatesEvent(userId: userId));
    } catch (e) {
      debugPrint('USER ID ERROR: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to load user information')),
        );
      }
    }
  }

  void _loadProductGroups(String targetId) {
    selectedTargetId = targetId;
    if (userId.isEmpty || selectedTargetId.isEmpty) return;

    productGroupsBloc.add(
      GetGrouupWiseAchivePointsEvent(
        userId: userId,
        targetId: selectedTargetId,
      ),
    );
  }

  @override
  void dispose() {
    productGroupsBloc.close();
    bloc.close();
    super.dispose();
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: bloc,
      child: Scaffold(
        backgroundColor: background,

        // ===================================================
        // APP BAR
        // ===================================================
        appBar: CustomAppBar(
      //  backgroundColor: context.appBackground,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new,
              size: 19,
              // color: context.primaryTextColor,
            ),
            onPressed: () {
              context.go(AppRouter.home);
            },
          ),
          title: ' Target And Achievement',
          subtitle: ' Sales Wise',
        ),

        // ===================================================
        // BODY
        // ===================================================
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // _buildHeader(),

              Expanded(
                child: BlocConsumer<SalesTargetBloc, SalesTargetState>(
                  listenWhen: (previous, current) =>
                      previous.datesStatus != TargetDatesStatus.success &&
                      current.datesStatus == TargetDatesStatus.success,
                  listener: (context, state) {
                    final selectedDate = state.selectedDate;
                    if (selectedDate != null) {
                      _loadProductGroups(selectedDate.monthlyCollectionId);
                    }
                  },
                  builder: (context, state) {
                    // ---------------------------------------
                    // TARGET DATES LOADING
                    // ---------------------------------------

                    if (state.datesStatus == TargetDatesStatus.loading) {
                      return const CustomLoader();
                    }

                    // ---------------------------------------
                    // TARGET DATES FAILURE
                    // ---------------------------------------

                    if (state.datesStatus == TargetDatesStatus.failure) {
                      return _buildMessage(
                        state.message ?? 'Unable to load target dates',
                      );
                    }

                    // ---------------------------------------
                    // NO TARGET DATES
                    // ---------------------------------------

                    if (state.targetDates.isEmpty) {
                      return _buildMessage('No target dates found');
                    }

                    // ---------------------------------------
                    // CONTENT
                    // ---------------------------------------

                    return RefreshIndicator(
                      color: primaryGreen,

                      onRefresh: () async {
                        if (userId.isEmpty) {
                          return;
                        }

                        bloc.add(LoadTargetDatesEvent(userId: userId));

                        await bloc.stream.firstWhere(
                          (state) =>
                              state.datesStatus != TargetDatesStatus.loading,
                        );
                      },

                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),

                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),

                        children: [
                          _buildMonthDropdown(state),

                          const SizedBox(height: 12),

                          _buildTargetContent(state),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // HEADER
  // =========================================================

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
      decoration: BoxDecoration(
        color: primaryGreen,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: context.onPrimaryColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.analytics_outlined,
              color: context.onPrimaryColor,
              size: 23,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Target Achievement',
                  style: TextStyle(
                    color: context.onPrimaryColor,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),

                SizedBox(height: 2),

                Text(
                  'Sales performance overview',
                  style: TextStyle(
                    color: context.onPrimaryColor.withValues(alpha: 0.7),
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // MONTH DROPDOWN
  // =========================================================

  Widget _buildMonthDropdown(SalesTargetState state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: context.cardBackgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
        boxShadow: [
          BoxShadow(
            color: context.appColors.shadow.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: primaryGreen.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.calendar_month_outlined,
              color: primaryGreen,
              size: 19,
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<SalesTargetDateEntity>(
                value: state.selectedDate,

                isExpanded: true,

                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: context.secondaryTextColor,
                ),

                hint: Text(
                  'Select Month',
                  style: TextStyle(
                    fontSize: 14,
                    color: context.secondaryTextColor,
                  ),
                ),

                items: state.targetDates
                    .map(
                      (date) => DropdownMenuItem<SalesTargetDateEntity>(
                        value: date,
                        child: Text(
                          date.monthName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.primaryTextColor,
                          ),
                        ),
                      ),
                    )
                    .toList(),

                onChanged: (value) {
                  if (value == null) {
                    return;
                  }

                  _loadProductGroups(value.monthlyCollectionId);
                  print('selectedTargetId$selectedTargetId');
                  bloc.add(
                    SelectTargetDateEvent(selectedDate: value, userId: userId),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // TARGET CONTENT
  // =========================================================

  Widget _buildTargetContent(SalesTargetState state) {
    // ---------------------------------------
    // TARGET LOADING
    // ---------------------------------------

    if (state.targetStatus == SalesTargetStatus.loading) {
      return const Padding(
        padding: EdgeInsets.only(top: 50),
        child: CustomLoader(),
      );
    }

    // ---------------------------------------
    // TARGET FAILURE
    // ---------------------------------------

    if (state.targetStatus == SalesTargetStatus.failure) {
      return _buildMessage(state.message ?? 'No record found');
    }

    // ---------------------------------------
    // TARGET NULL
    // ---------------------------------------

    final target = state.target;

    if (target == null) {
      return _buildMessage('No record found');
    }

    // ---------------------------------------
    // SUCCESS
    // ---------------------------------------

    return Column(
      children: [
        _buildSummaryCards(target),

        const SizedBox(height: 12),

        _buildProductGroups(),
        const SizedBox(height: 12),
        _buildChartCard(target),
      ],
    );
  }

  // =========================================================
  // SUMMARY CARDS
  // =========================================================

  Widget _buildProductGroups() {
    return BlocBuilder<SalesTargetBloc, SalesTargetState>(
      bloc: productGroupsBloc,
      builder: (context, state) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.cardBackgroundColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.category_rounded, color: primaryGreen),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Product Groups',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Tap a group for the amount breakdown',
                          style: TextStyle(
                            fontSize: 11,
                            color: context.secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (state.targetStatus == SalesTargetStatus.initial ||
                  state.targetStatus == SalesTargetStatus.loading)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CustomLoader()),
                )
              else if (state.targetStatus == SalesTargetStatus.failure)
                Column(
                  children: [
                    Text(state.message ?? 'Unable to load product groups'),
                    TextButton.icon(
                      onPressed: () => _loadProductGroups(selectedTargetId),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                )
              else if (state.argetwisepoint.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: Text('No product groups available')),
                )
              else
                ...state.argetwisepoint.map(
                  (group) => SalesGroupTile(
                    key: ValueKey((selectedTargetId, group.productGroupId, group.groupType)),
                    group: group,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryCards(dynamic target) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'Target in Pts.',
                value: target.totalTarget.toString(),
                icon: Icons.flag_outlined,
                color: context.appColors.secondary,
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: _buildStatCard(
                title: 'Achieved in Pts.',
                value: target.totalAchieved.toString(),
                icon: Icons.check_circle_outline,
                color: achievedColor,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'Pending in Pts.',
                value: target.totalPending.toString(),
                icon: Icons.pending_actions_outlined,
                color: pendingColor,
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: _buildStatCard(
                title: 'Achievement',
                value: '${target.percentage}%',
                icon: Icons.percent_rounded,
                color: primaryGreen,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'Achieved in Rs.(Dispatch - Sales Return)',
                value: target.achievementAmount.toString(),
                icon: Icons.check_circle_outline,
                color: achievedColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =========================================================
  // STAT CARD
  // =========================================================

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: context.cardBackgroundColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: context.borderColor),
        boxShadow: [
          BoxShadow(
            color: context.appColors.shadow.withValues(alpha: 0.035),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 20),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: context.secondaryTextColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    color: context.primaryTextColor,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // CHART
  // =========================================================

  Widget _buildChartCard(dynamic target) {
    final double total = double.tryParse(target.totalTarget.toString()) ?? 0;

    final double achieved =
        double.tryParse(target.totalAchieved.toString()) ?? 0;

    double achievedPercent = 0;

    if (total > 0) {
      achievedPercent = (achieved / total) * 100;
    }

    achievedPercent = achievedPercent.clamp(0, 100);

    final double pendingPercent = 100 - achievedPercent;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: context.cardBackgroundColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.borderColor),
        boxShadow: [
          BoxShadow(
            color: context.appColors.shadow.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // -----------------------------------------
          // TITLE
          // -----------------------------------------
          Row(
            children: [
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: primaryGreen.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.donut_large_outlined,
                  color: primaryGreen,
                  size: 18,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Achievement Overview',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.primaryTextColor,
                      ),
                    ),

                    SizedBox(height: 2),

                    Text(
                      'Target vs sales',
                      style: TextStyle(
                        fontSize: 11,
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          // -----------------------------------------
          // PIE CHART
          // -----------------------------------------
          SizedBox(
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    centerSpaceRadius: 56,
                    sectionsSpace: 2,
                    startDegreeOffset: -90,
                    borderData: FlBorderData(show: false),

                    sections: [
                      if (pendingPercent > 0)
                        PieChartSectionData(
                          value: pendingPercent,
                          title: '',
                          radius: 72,
                          color: pendingColor,
                          showTitle: false,
                        ),

                      if (achievedPercent > 0)
                        PieChartSectionData(
                          value: achievedPercent,
                          title: '',
                          radius: 72,
                          color: achievedColor,
                          showTitle: false,
                        ),
                    ],
                  ),
                ),

                // -------------------------------------
                // CENTER VALUE
                // -------------------------------------
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${achievedPercent.toStringAsFixed(2)}%',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: context.primaryTextColor,
                        letterSpacing: -1,
                      ),
                    ),

                    const SizedBox(height: 1),

                    Text(
                      'Achieved',
                      style: TextStyle(
                        fontSize: 11,
                        color: context.secondaryTextColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),

          // -----------------------------------------
          // LEGEND
          // -----------------------------------------
          Row(
            children: [
              Expanded(
                child: _buildLegendItem(
                  color: achievedColor,
                  title: 'Sales in Pts',
                  value: '${achievedPercent.toStringAsFixed(0)}%',
                ),
              ),

              Expanded(
                child: _buildLegendItem(
                  color: pendingColor,
                  title: 'Pending Target in Pts',
                  value: '${pendingPercent.toStringAsFixed(0)}%',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================================================
  // LEGEND
  // =========================================================

  Widget _buildLegendItem({
    required Color color,
    required String title,
    required String value,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          height: 9,
          width: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),

        const SizedBox(width: 6),

        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: context.primaryTextColor,
                ),
              ),

              Text(
                value,
                style: TextStyle(
                  fontSize: 10,
                  color: context.secondaryTextColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================
  // MESSAGE
  // =========================================================

  Widget _buildMessage(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 70,
              width: 70,
              decoration: BoxDecoration(
                color: primaryGreen.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.analytics_outlined,
                size: 34,
                color: primaryGreen,
              ),
            ),

            const SizedBox(height: 14),

            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: context.secondaryTextColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
