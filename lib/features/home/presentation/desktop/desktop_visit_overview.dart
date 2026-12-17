
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'desktop_theme.dart';

// ==========================================================
// CHART DATA MODEL
// ==========================================================

class DesktopVisitPoint {
  final String label;

  final double dealerVisits;

  final double farmerVisits;

  const DesktopVisitPoint({
    required this.label,
    required this.dealerVisits,
    required this.farmerVisits,
  });
}

// ==========================================================
// VISIT OVERVIEW WIDGET
// ==========================================================

class DesktopVisitOverview extends StatefulWidget {
  final String dealerCount;

  final String farmerCount;

  final List<DesktopVisitPoint> points;

  final String selectedPeriod;

  final ValueChanged<String>? onPeriodChanged;

  final bool isLoading;

  const DesktopVisitOverview({
    super.key,
    required this.dealerCount,
    required this.farmerCount,
    required this.points,

    this.selectedPeriod = 'Week',

    this.onPeriodChanged,

    this.isLoading = false,
  });

  @override
  State<DesktopVisitOverview> createState() =>
      _DesktopVisitOverviewState();
}

class _DesktopVisitOverviewState
    extends State<DesktopVisitOverview> {

  int? _hoveredIndex;

  @override
  void didUpdateWidget(
    covariant DesktopVisitOverview oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.points != widget.points ||
        oldWidget.selectedPeriod != widget.selectedPeriod) {

      _hoveredIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),

      decoration: DesktopTheme.cardDecoration(),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [

          // ==============================================
          // HEADER
          // ==============================================

          _buildHeader(),

          const SizedBox(height: 20),

          // ==============================================
          // TOTAL COUNTS
          // ==============================================

          Row(
            children: [

              Expanded(
                child: _buildSummary(
                  label: 'Dealer Visits',

                  value: widget.dealerCount,

                  color: DesktopTheme.dealerChart,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _buildSummary(
                  label: 'Farmer Visits',

                  value: widget.farmerCount,

                  color: DesktopTheme.primaryDark,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ==============================================
          // CHART
          // ==============================================

          if (widget.isLoading)

            const SizedBox(
              height: 230,

              child: Center(
                child: CircularProgressIndicator(
                  color: DesktopTheme.primary,
                ),
              ),
            )

          else if (widget.points.isEmpty)

            const SizedBox(
              height: 230,

              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [

                    Icon(
                      Icons.bar_chart_rounded,
                      color: DesktopTheme.mutedText,
                      size: 44,
                    ),

                    SizedBox(height: 10),

                    Text(
                      'No visit data available',

                      style: DesktopTheme.body,
                    ),
                  ],
                ),
              ),
            )

          else

            _buildChart(),

          const SizedBox(height: 18),

          // ==============================================
          // CHART LEGEND
          // ==============================================

          Wrap(
            alignment: WrapAlignment.center,

            spacing: 24,

            runSpacing: 10,

            children: [

              _buildLegend(
                'Dealer Visits',
                DesktopTheme.dealerChart,
              ),

              _buildLegend(
                'Farmer Visits',
                DesktopTheme.farmerChart,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // HEADER
  // ==========================================================

  Widget _buildHeader() {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,

      crossAxisAlignment: WrapCrossAlignment.center,

      spacing: 10,

      runSpacing: 12,

      children: [

        Row(
          mainAxisSize: MainAxisSize.min,

          children: [

            Container(
              width: 42,
              height: 42,

              decoration: BoxDecoration(
                color: DesktopTheme.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),

              child: const Icon(
                Icons.bar_chart_rounded,
                size: 26,
                color: DesktopTheme.primary,
              ),
            ),

            const SizedBox(width: 12),

            const Text(
              'Visit Overview',
              style: DesktopTheme.sectionTitle,
            ),
          ],
        ),

        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
          ),

          decoration: BoxDecoration(
            color: Colors.white,

            borderRadius: BorderRadius.circular(24),

            border: Border.all(
              color: DesktopTheme.border,
            ),
          ),

          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: widget.selectedPeriod == 'Month'
                  ? 'Month'
                  : 'Week',

              borderRadius: BorderRadius.circular(12),

              isDense: true,

              padding: const EdgeInsets.symmetric(
                vertical: 10,
              ),

              style: DesktopTheme.body,

              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
              ),

              items: const [

                DropdownMenuItem(
                  value: 'Week',
                  child: Text('Week'),
                ),

                DropdownMenuItem(
                  value: 'Month',
                  child: Text('Month'),
                ),
              ],

              onChanged: widget.onPeriodChanged == null
                  ? null
                  : (value) {
                      if (value != null) {
                        widget.onPeriodChanged!(value);
                      }
                    },
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // SUMMARY
  // ==========================================================

  Widget _buildSummary({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),

        borderRadius: BorderRadius.circular(12),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Text(
            label,
            style: DesktopTheme.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 6),

          Text(
            value,

            maxLines: 1,

            overflow: TextOverflow.ellipsis,

            style: DesktopTheme.cardValue.copyWith(
              fontSize: 23,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // INTERACTIVE CHART
  // ==========================================================

  Widget _buildChart() {
    return LayoutBuilder(
      builder: (context, constraints) {

        final chartWidth = math.max(
          constraints.maxWidth,
          widget.points.length * 42.0 + 50,
        );

        const chartHeight = 240.0;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,

          child: SizedBox(
            width: chartWidth,

            height: chartHeight,

            child: MouseRegion(

              onHover: (event) {

                const leftPadding = 40.0;
                const rightPadding = 12.0;

                final usableWidth =
                    chartWidth -
                    leftPadding -
                    rightPadding;

                if (event.localPosition.dx < leftPadding ||
                    event.localPosition.dx >
                        chartWidth - rightPadding ||
                    event.localPosition.dy < 18 ||
                    event.localPosition.dy >
                        chartHeight - 34) {

                  if (_hoveredIndex != null) {
                    setState(() {
                      _hoveredIndex = null;
                    });
                  }

                  return;
                }

                final itemWidth =
                    usableWidth / widget.points.length;

                final index = (
                  (event.localPosition.dx - leftPadding) /
                      itemWidth
                ).floor();

                if (index >= 0 &&
                    index < widget.points.length &&
                    index != _hoveredIndex) {

                  setState(() {
                    _hoveredIndex = index;
                  });
                }
              },

              onExit: (_) {
                setState(() {
                  _hoveredIndex = null;
                });
              },

              child: Stack(
                children: [

                  Positioned.fill(
                    child: CustomPaint(
                      painter: _VisitChartPainter(
                        points: widget.points,

                        hoveredIndex: _hoveredIndex,
                      ),
                    ),
                  ),

                  if (_hoveredIndex != null &&
                      _hoveredIndex! < widget.points.length)

                    Positioned(
                      top: 0,
                      right: 8,

                      child: _buildTooltip(
                        widget.points[_hoveredIndex!],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTooltip(DesktopVisitPoint point) {
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.all(12),

        decoration: BoxDecoration(
          color: DesktopTheme.sidebar,

          borderRadius: BorderRadius.circular(10),

          boxShadow: DesktopTheme.cardShadow,
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          mainAxisSize: MainAxisSize.min,

          children: [

            Text(
              point.label,

              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Dealer: ${point.dealerVisits.toStringAsFixed(0)}',

              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              'Farmer: ${point.farmerVisits.toStringAsFixed(0)}',

              style: const TextStyle(
                color: DesktopTheme.farmerChart,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,

      children: [

        Container(
          width: 11,
          height: 11,

          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),

        const SizedBox(width: 7),

        Text(
          label,
          style: DesktopTheme.caption,
        ),
      ],
    );
  }
}

// ==========================================================
// CUSTOM CHART PAINTER
// ==========================================================

class _VisitChartPainter extends CustomPainter {
  final List<DesktopVisitPoint> points;

  final int? hoveredIndex;

  const _VisitChartPainter({
    required this.points,
    this.hoveredIndex,
  });

  double _safeValue(double value) {
    if (!value.isFinite || value < 0) {
      return 0;
    }

    return value;
  }

  double _getMaxValue() {
    double highest = 0;

    for (final point in points) {

      highest = math.max(
        highest,
        _safeValue(point.dealerVisits),
      );

      highest = math.max(
        highest,
        _safeValue(point.farmerVisits),
      );
    }

    if (highest <= 0) return 4;

    final rawStep = highest / 4;

    final magnitude = math.pow(
      10,
      (math.log(rawStep) / math.ln10).floor(),
    ).toDouble();

    final normalized = rawStep / magnitude;

    final niceStep = normalized <= 1
        ? 1.0
        : normalized <= 2
            ? 2.0
            : normalized <= 5
                ? 5.0
                : 10.0;

    return math.max(1.0, niceStep * magnitude) * 4;
  }

  @override
  void paint(Canvas canvas, Size size) {

    if (points.isEmpty) return;

    const left = 40.0;
    const top = 18.0;
    const right = 12.0;
    const bottom = 34.0;

    final chartWidth = size.width - left - right;

    final chartHeight = size.height - top - bottom;

    if (chartWidth <= 0 || chartHeight <= 0) {
      return;
    }

    final maxValue = _getMaxValue();

    final bottomY = top + chartHeight;

    final itemWidth = chartWidth / points.length;

    final barWidth =
        math.min(22.0, itemWidth * 0.30);

    final gridPaint = Paint()
      ..color = DesktopTheme.border
      ..strokeWidth = 1;

    // ======================================================
    // HORIZONTAL GRID AND Y-AXIS
    // ======================================================

    for (int i = 0; i <= 4; i++) {

      final y = top + chartHeight * i / 4;

      final value = maxValue * (4 - i) / 4;

      double startX = left;

      while (startX < size.width - right) {

        canvas.drawLine(
          Offset(startX, y),

          Offset(
            math.min(
              startX + 4,
              size.width - right,
            ),
            y,
          ),

          gridPaint,
        );

        startX += 8;
      }

      _drawText(
        canvas,

        value.toStringAsFixed(0),

        Offset(left - 8, y - 6),

        alignRight: true,
      );
    }

    // ======================================================
    // DRAW BARS
    // ======================================================

    for (int i = 0; i < points.length; i++) {

      final point = points[i];

      final centerX =
          left + itemWidth * i + itemWidth / 2;

      final dealerHeight =
          (_safeValue(point.dealerVisits) /
              maxValue) *
              chartHeight;

      final farmerHeight =
          (_safeValue(point.farmerVisits) /
              maxValue) *
              chartHeight;

      // Hover background

      if (hoveredIndex == i) {

        final hoverPaint = Paint()
          ..color = DesktopTheme.primary
              .withValues(alpha: 0.05);

        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              left + itemWidth * i,
              top,
              itemWidth,
              chartHeight,
            ),

            const Radius.circular(8),
          ),

          hoverPaint,
        );
      }

      // Dealer Bar

      _drawBar(
        canvas: canvas,

        x: centerX - barWidth - 2,

        bottomY: bottomY,

        height: dealerHeight,

        width: barWidth,

        topColor: const Color(0xFF24984D),

        bottomColor: const Color(0xFF087C2C),
      );

      // Farmer Bar

      _drawBar(
        canvas: canvas,

        x: centerX + 2,

        bottomY: bottomY,

        height: farmerHeight,

        width: barWidth,

        topColor: const Color(0xFFBAE8AE),

        bottomColor: const Color(0xFF87CD81),
      );

      // X-Axis Label

      _drawText(
        canvas,

        point.label,

        Offset(centerX, bottomY + 10),

        alignCenter: true,

        maxWidth: itemWidth - 2,
      );
    }
  }

  // ==========================================================
  // ROUNDED GRADIENT BAR
  // ==========================================================

  void _drawBar({
    required Canvas canvas,
    required double x,
    required double bottomY,
    required double height,
    required double width,
    required Color topColor,
    required Color bottomColor,
  }) {

    if (height <= 0) return;

    final rect = Rect.fromLTWH(
      x,

      bottomY - height,

      width,

      height,
    );

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,

        end: Alignment.bottomCenter,

        colors: [
          topColor,
          bottomColor,
        ],
      ).createShader(rect);

    canvas.drawRRect(
      RRect.fromRectAndCorners(
        rect,

        topLeft: const Radius.circular(5),

        topRight: const Radius.circular(5),

        bottomLeft: const Radius.circular(2),

        bottomRight: const Radius.circular(2),
      ),

      paint,
    );
  }

  // ==========================================================
  // DRAW CHART TEXT
  // ==========================================================

  void _drawText(
    Canvas canvas,

    String text,

    Offset position, {

    bool alignRight = false,

    bool alignCenter = false,

    double maxWidth = 100,
  }) {

    final textPainter = TextPainter(
      text: TextSpan(
        text: text,

        style: const TextStyle(
          fontSize: 11,

          color: DesktopTheme.secondaryText,
        ),
      ),

      textDirection: TextDirection.ltr,

      maxLines: 1,

      ellipsis: '…',
    )..layout(
        maxWidth: math.max(1.0, maxWidth),
      );

    double x = position.dx;

    if (alignRight) {
      x -= textPainter.width;
    }

    if (alignCenter) {
      x -= textPainter.width / 2;
    }

    textPainter.paint(
      canvas,

      Offset(x, position.dy),
    );

    textPainter.dispose();
  }

  @override
  bool shouldRepaint(
    covariant _VisitChartPainter oldDelegate,
  ) {

    return oldDelegate.points != points ||
        oldDelegate.hoveredIndex != hoveredIndex;
  }
}
