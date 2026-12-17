
import 'package:flutter/material.dart';

import 'package:solufine/features/home/doman/home_entity/homevisit_entity.dart';

import 'desktop_theme.dart';

class DesktopVisitStatistics extends StatefulWidget {
  final HomeVisitEntity? data;

  final bool isLoading;

  final VoidCallback? onDealerNotVisitedTap;

  final VoidCallback? onFarmerNotVisitedTap;

  const DesktopVisitStatistics({
    super.key,
    required this.data,
    this.isLoading = false,
    this.onDealerNotVisitedTap,
    this.onFarmerNotVisitedTap,
  });

  @override
  State<DesktopVisitStatistics> createState() =>
      _DesktopVisitStatisticsState();
}

class _DesktopVisitStatisticsState
    extends State<DesktopVisitStatistics> {

  bool _showNotVisited = true;

  // ==========================================================
  // DYNAMIC API VALUE FORMATTER
  // ==========================================================

  String _value(Object? value) {
    if (value == null) {
      return '--';
    }

    final result = value.toString().trim();

    if (result.isEmpty ||
        result.toLowerCase() == 'null') {
      return '--';
    }

    return result;
  }

  // ==========================================================
  // MAIN WIDGET
  // ==========================================================

  @override
  Widget build(BuildContext context) {

    // DYNAMIC: Data received from HomeBloc
    final data = widget.data;

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(
        DesktopTheme.cardPadding,
      ),

      decoration: DesktopTheme.cardDecoration(),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [

          _buildHeader(),

          const SizedBox(height: 20),

          // ================================================
          // LOADING STATE
          // ================================================

          if (widget.isLoading && data == null)

            _buildLoading()

          // ================================================
          // DATA NOT AVAILABLE
          // ================================================

          else if (data == null || !data.status)

            _buildEmptyState()

          // ================================================
          // DYNAMIC API DATA
          // ================================================

          else ...[

            _buildStatisticsTable(data),

            const SizedBox(height: 18),

            _buildUniqueVisits(data),

            const SizedBox(height: 16),

            const Divider(
              height: 1,
              color: DesktopTheme.divider,
            ),

            _buildNotVisitedHeader(),

            AnimatedSize(
              duration: const Duration(
                milliseconds: 220,
              ),

              curve: Curves.easeInOut,

              alignment: Alignment.topCenter,

              child: _showNotVisited

                  ? _buildNotVisitedSection(data)

                  : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================================
  // HEADER
  // ==========================================================

  Widget _buildHeader() {
    return Row(
      children: [

        Container(
          width: 44,
          height: 44,

          decoration: DesktopTheme.iconDecoration(
            DesktopTheme.primary,
          ),

          child: const Icon(
            Icons.layers_outlined,
            color: DesktopTheme.primary,
            size: 25,
          ),
        ),

        const SizedBox(width: 12),

        const Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              Text(
                'Visit Statistics',
                style: DesktopTheme.sectionTitle,
              ),

              SizedBox(height: 4),

              Text(
                'Daily and monthly performance',
                style: DesktopTheme.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // DYNAMIC STATISTICS TABLE
  // ==========================================================

  Widget _buildStatisticsTable(HomeVisitEntity data) {

    return Column(
      children: [

        // TABLE HEADING
        _buildTableRow(
          title: 'Activity',
          today: 'Today',
          month: 'Month',
          isHeader: true,
        ),

        const SizedBox(height: 5),

        // ================================================
        // DYNAMIC DEALER VISITS
        // ================================================

        _buildTableRow(

          title: 'Dealer',

          today: _value(data.todayDealerCnt),

          month: _value(data.monthlyDealerCnt),

          icon: Icons.storefront_outlined,

          iconColor: DesktopTheme.info,
        ),

        const Divider(
          height: 1,
          color: DesktopTheme.divider,
        ),

        // ================================================
        // DYNAMIC FARMER VISITS
        // ================================================

        _buildTableRow(

          title: 'Farmer',

          today: _value(data.todayFarmerCnt),

          month: _value(data.monthlyFarmerCnt),

          icon: Icons.groups_outlined,

          iconColor: DesktopTheme.primary,
        ),

        const SizedBox(height: 6),

        // ================================================
        // DYNAMIC TOTAL VISITS
        // ================================================

        _buildTableRow(

          title: 'Total',

          today: _value(data.todayTotalVisit),

          month: _value(data.monthlyTotalVisit),

          isTotal: true,
        ),
      ],
    );
  }

  // ==========================================================
  // COMMON TABLE ROW DESIGN
  // ==========================================================

  Widget _buildTableRow({
    required String title,
    required String today,
    required String month,

    IconData? icon,

    Color iconColor = DesktopTheme.primary,

    bool isHeader = false,

    bool isTotal = false,
  }) {

    final textStyle = TextStyle(

      fontSize: isTotal ? 15 : 13,

      fontWeight: isTotal || isHeader
          ? FontWeight.w700
          : FontWeight.w500,

      color: isTotal || isHeader
          ? DesktopTheme.primaryDark
          : DesktopTheme.text,
    );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 15,
      ),

      decoration: BoxDecoration(

        color: isTotal
            ? DesktopTheme.primaryLight
            : isHeader
                ? const Color(0xFFF0F5EF)
                : Colors.transparent,

        borderRadius: BorderRadius.circular(10),
      ),

      child: Row(
        children: [

          // ACTIVITY NAME
          Expanded(
            flex: 2,

            child: Row(
              children: [

                if (icon != null) ...[

                  Icon(
                    icon,
                    size: 18,
                    color: iconColor,
                  ),

                  const SizedBox(width: 8),
                ],

                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle,
                  ),
                ),
              ],
            ),
          ),

          // TODAY'S DYNAMIC VALUE
          Expanded(
            child: Text(
              today,
              textAlign: TextAlign.center,
              style: textStyle,
            ),
          ),

          // MONTHLY DYNAMIC VALUE
          Expanded(
            child: Text(
              month,
              textAlign: TextAlign.end,
              style: textStyle,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // DYNAMIC UNIQUE MONTHLY VISITS
  // ==========================================================

  Widget _buildUniqueVisits(HomeVisitEntity data) {

    return Container(
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(

        color: DesktopTheme.background,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(
          color: DesktopTheme.border,
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          const Text(
            'Unique Monthly Visits',
            style: DesktopTheme.tableHeader,
          ),

          const SizedBox(height: 14),

          Row(
            children: [

              Expanded(
                child: _buildUniqueItem(

                  label: 'Dealers',

                  // DYNAMIC API DATA
                  value: _value(
                    data.monthlyUniqueDealerCnt,
                  ),

                  color: DesktopTheme.info,

                  icon: Icons.storefront_outlined,
                ),
              ),

              Container(
                height: 44,
                width: 1,
                color: DesktopTheme.border,
              ),

              const SizedBox(width: 14),

              Expanded(
                child: _buildUniqueItem(

                  label: 'Farmers',

                  // DYNAMIC API DATA
                  value: _value(
                    data.monthlyUniqueFarmerCnt,
                  ),

                  color: DesktopTheme.primary,

                  icon: Icons.groups_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUniqueItem({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
  }) {

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [

        Row(
          children: [

            Icon(
              icon,
              color: color,
              size: 17,
            ),

            const SizedBox(width: 6),

            Expanded(
              child: Text(
                label,
                style: DesktopTheme.caption,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        Text(
          value,

          style: DesktopTheme.cardValue.copyWith(
            fontSize: 22,
            color: color,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // NOT VISITED EXPANDABLE HEADER
  // ==========================================================

  Widget _buildNotVisitedHeader() {

    return Material(
      color: Colors.transparent,

      child: InkWell(
        borderRadius: BorderRadius.circular(10),

        onTap: () {
          setState(() {
            _showNotVisited = !_showNotVisited;
          });
        },

        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 14,
          ),

          child: Row(
            children: [

              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [

                    Text(
                      'Not Visited',
                      style: DesktopTheme.sectionTitle,
                    ),

                    SizedBox(height: 4),

                    Text(
                      'Last 30 days',
                      style: DesktopTheme.caption,
                    ),
                  ],
                ),
              ),

              AnimatedRotation(

                turns: _showNotVisited ? 0.5 : 0,

                duration: const Duration(
                  milliseconds: 200,
                ),

                child: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: DesktopTheme.secondaryText,
                  size: 24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // DYNAMIC NOT VISITED DEALERS AND FARMERS
  // ==========================================================

  Widget _buildNotVisitedSection(
    HomeVisitEntity data,
  ) {

    return LayoutBuilder(
      builder: (context, constraints) {

        final wide =
            constraints.maxWidth >= 300;

        final dealerCard = _buildNotVisitedCard(

          title: 'Dealers',

          // DYNAMIC NOT VISITED DEALERS
          value: _value(
            data.lastThirNotVisitDealer,
          ),

          // DYNAMIC TOTAL DEALERS
          total: _value(
            data.totalDealerCount,
          ),

          icon: Icons.storefront_outlined,

          color: DesktopTheme.warning,

          onTap: widget.onDealerNotVisitedTap,
        );

        final farmerCard = _buildNotVisitedCard(

          title: 'Farmers',

          // DYNAMIC NOT VISITED FARMERS
          value: _value(
            data.lastThirNotVisitFarmer,
          ),

          // DYNAMIC TOTAL FARMERS
          total: _value(
            data.totalFarmerCount,
          ),

          icon: Icons.groups_outlined,

          color: DesktopTheme.danger,

          onTap: widget.onFarmerNotVisitedTap,
        );

        if (wide) {

          return Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              Expanded(child: dealerCard),

              const SizedBox(width: 12),

              Expanded(child: farmerCard),
            ],
          );
        }

        return Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [

            dealerCard,

            const SizedBox(height: 12),

            farmerCard,
          ],
        );
      },
    );
  }

  // ==========================================================
  // NOT VISITED CARD
  // ==========================================================

  Widget _buildNotVisitedCard({
    required String title,
    required String value,
    required String total,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {

    return Material(

      color: color.withValues(alpha: 0.06),

      borderRadius: BorderRadius.circular(14),

      clipBehavior: Clip.antiAlias,

      child: InkWell(

        onTap: onTap,

        child: Container(

          width: double.infinity,

          padding: const EdgeInsets.all(14),

          decoration: BoxDecoration(

            borderRadius:
                BorderRadius.circular(14),

            border: Border.all(
              color: color.withValues(
                alpha: 0.12,
              ),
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

                    decoration:
                        DesktopTheme.iconDecoration(
                      color,
                    ),

                    child: Icon(
                      icon,
                      color: color,
                      size: 21,
                    ),
                  ),

                  const Spacer(),

                  if (onTap != null)

                    Icon(
                      Icons.arrow_outward_rounded,
                      size: 16,
                      color: color,
                    ),
                ],
              ),

              const SizedBox(height: 12),

              Text(
                title,
                style: DesktopTheme.caption,
              ),

              const SizedBox(height: 6),

              // DYNAMIC COUNT
              Text(
                value,

                style:
                    DesktopTheme.cardValue.copyWith(
                  color: color,
                  fontSize: 26,
                ),
              ),

              const SizedBox(height: 4),

              // DYNAMIC TOTAL
              Text(
                'Total: $total',

                style: DesktopTheme.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // LOADING INDICATOR
  // ==========================================================

  Widget _buildLoading() {

    return const SizedBox(
      height: 260,

      child: Center(
        child: CircularProgressIndicator(
          color: DesktopTheme.primary,
        ),
      ),
    );
  }

  // ==========================================================
  // EMPTY OR FAILED API RESPONSE
  // ==========================================================

  Widget _buildEmptyState() {

    return const SizedBox(
      height: 260,

      child: Center(
        child: Column(

          mainAxisSize: MainAxisSize.min,

          children: [

            Icon(
              Icons.bar_chart_rounded,

              color: DesktopTheme.mutedText,

              size: 46,
            ),

            SizedBox(height: 12),

            Text(
              'Visit statistics unavailable',

              style: DesktopTheme.body,
            ),

            SizedBox(height: 6),

            Text(
              'No visit data received from the API.',

              textAlign: TextAlign.center,

              style: DesktopTheme.caption,
            ),
          ],
        ),
      ),
    );
  }
}
