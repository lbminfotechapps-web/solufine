import 'package:flutter/material.dart';
import 'package:solufine/core/theme/app_colors.dart';
import 'package:solufine/core/theme/app_theme_context.dart';

import '../domain/fertilizer_models.dart';

Color fertilizerProductColor(BuildContext context, int index) {
  final colors = context.appColors;
  final productColors = [colors.primary, colors.secondary, colors.tertiary];
  return productColors[index % productColors.length];
}

Color _successColor(BuildContext context) =>
    context.appColors.brightness == Brightness.dark
        ? AppColors.darkSuccessColor
        : AppColors.success;

Color _warningColor(BuildContext context) =>
    context.appColors.brightness == Brightness.dark
        ? AppColors.accentYellow
        : AppColors.warningColor;

String kg(double value) =>
    '${value.toStringAsFixed(2)} kg';

// ==========================================================
// COMMON COMPACT PANEL
// ==========================================================

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? context.cardBackgroundColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.borderColor,
        ),
        boxShadow: [
          BoxShadow(
            color: context.appColors.shadow.withValues(alpha: 0.02),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ==========================================================
// SECTION HEADING
// ==========================================================

class SectionHeading extends StatelessWidget {
  const SectionHeading(
    this.number,
    this.title, {
    super.key,
  });

  final String number;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 25,
          height: 25,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.appColors.primaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            number,
            style: TextStyle(
              color: context.primaryColor,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              color: context.primaryTextColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

// ==========================================================
// COMPACT PREMIUM HEADER
// ==========================================================

class FarmHero extends StatelessWidget {
  const FarmHero({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            context.appColors.primaryContainer,
            context.appColors.secondaryContainer,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -25,
            top: -45,
            child: Container(
              height: 150,
              width: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.appColors.onPrimaryContainer.withValues(alpha: .06),
              ),
            ),
          ),

          Positioned(
            right: 12,
            bottom: -30,
            child: Container(
              height: 100,
              width: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.appColors.onPrimaryContainer.withValues(alpha: .05),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SOLUFINE • SMART FARMING',
                        style: TextStyle(
                          color: context.appColors.onPrimaryContainer,
                          fontSize: 10,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      SizedBox(height: 5),

                      Text(
                        'Precision Nutrition',
                        style: TextStyle(
                          color: context.appColors.onPrimaryContainer,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5,
                        ),
                      ),

                      SizedBox(height: 4),

                      Text(
                        'Calculate. Balance. Grow.',
                        style: TextStyle(
                          color: context.appColors.onPrimaryContainer,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                Container(
                  width: 65,
                  height: 65,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.appColors.onPrimaryContainer.withValues(alpha: .10),
                    border: Border.all(
                      color: context.appColors.onPrimaryContainer.withValues(alpha: .12),
                    ),
                  ),
                  child: Icon(
                    Icons.eco_rounded,
                    size: 39,
                    color: context.appColors.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// COMPACT NUTRIENT INPUT
// ==========================================================

class NutrientInputCard extends StatelessWidget {
  const NutrientInputCard({
    super.key,
   // required this.symbol,
    required this.label,
    required this.color,
    required this.controller,
    required this.onChanged,
  });

//  final String symbol;
  final String label;
  final Color color;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(9),

      decoration: BoxDecoration(
        color: color.withValues(alpha: .075),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: .13),
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Text(
          //   symbol,
          //   style: TextStyle(
          //     fontSize: 21,
          //     fontWeight: FontWeight.w800,
          //     color: color,
          //   ),
          // ),

          const SizedBox(height: 2),

          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(height: 8),

          TextFormField(
            controller: controller,

            onChanged: onChanged,

            keyboardType:
                const TextInputType.numberWithOptions(
              decimal: true,
            ),

            textAlign: TextAlign.center,

            style: TextStyle(
              color: context.primaryTextColor,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),

            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: context.appTheme.inputBackground,

              contentPadding:
                  const EdgeInsets.symmetric(
                vertical: 10,
                horizontal: 3,
              ),

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),

              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),

              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: color,
                  width: 1.5,
                ),
              ),

              errorStyle: const TextStyle(
                fontSize: 10,
              ),
            ),

            validator: (value) {
              final number =
                  double.tryParse(value ?? '');

              if (number == null ||
                  !number.isFinite ||
                  number < 0) {
                return 'Invalid';
              }

              return null;
            },
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// PREMIUM TOTAL FERTILIZER CARD
// ==========================================================

class TotalCard extends StatelessWidget {
  const TotalCard(
    this.result, {
    super.key,
  });

  final FertilizerResult result;

  @override
  Widget build(BuildContext context) {

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            context.appColors.primaryContainer,
            context.appColors.secondaryContainer,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total fertilizer required',
                  style: TextStyle(
                    color: context.appColors.onPrimaryContainer,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              Icon(
                Icons.inventory_2_outlined,
                size: 22,
                color: context.appColors.onPrimaryContainer,
              ),
            ],
          ),

          const SizedBox(height: 7),

          TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: 0,
              end: result.totalKg,
            ),

            duration:
                const Duration(milliseconds: 650),

            curve: Curves.easeOutCubic,

            builder: (context, value, child) {
              return FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: value.toStringAsFixed(2),
                        style: TextStyle(
                          color: context.appColors.onPrimaryContainer,
                          fontSize: 42,
                          letterSpacing: -1.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      TextSpan(
                        text: ' kg',
                        style: TextStyle(
                          color: context.appColors.onPrimaryContainer,
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 3),

          Text(
            '${result.input.crop}  •  '
            '${result.input.area.toStringAsFixed(2)} '
            '${result.input.unit.label}',

            style: TextStyle(
              color: context.appColors.onPrimaryContainer,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 14),

          // WEIGHT DISTRIBUTION BAR

          if (result.totalKg > 0)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),

              child: SizedBox(
                height: 9,

                child: Row(
                  children: [
                    for (
                      int i = 0;
                      i < result.products.length;
                      i++
                    )
                      if (result.products[i].kg > 0)
                        Expanded(
                          flex: (
                            result.products[i].kg /
                            result.totalKg *
                            10000
                          ).round().clamp(1, 10000).toInt(),

                          child: ColoredBox(
                            color: fertilizerProductColor(context, i),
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

// ==========================================================
// COMPACT FERTILIZER BAG
// ==========================================================

class FertilizerBag extends StatelessWidget {
  const FertilizerBag({
    super.key,
    required this.name,
    required this.grade,
    required this.color,
  });

  final String name;
  final String grade;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 43,

      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 3,
            left: 10,
            right: 10,

            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),

          Positioned(
            left: 3,
            right: 3,
            top: 7,
            bottom: 2,

            child: Container(
              decoration: BoxDecoration(
                color: color,

                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),

          Positioned(
            left: 6,
            right: 6,
            top: 17,

            child: Container(
              padding: const EdgeInsets.symmetric(
                vertical: 4,
                horizontal: 1,
              ),

              decoration: BoxDecoration(
                color: context.appColors.surface,
                borderRadius: BorderRadius.circular(3),
              ),

              child: FittedBox(
                fit: BoxFit.scaleDown,

                child: Text(
                  name,

                  style: TextStyle(
                    fontSize: 10,
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// SPACE OPTIMIZED FERTILIZER PRODUCT ROW
// ==========================================================

class ProductCard extends StatelessWidget {
  const ProductCard(
    this.product,
    this.total,
    this.color, {
    super.key,
  });

  final FertilizerQuantity product;
  final double total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final double share =
        total > 0 ? product.kg / total : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 8,
      ),

      child: Row(
        children: [
          // PRODUCT ICON

          Container(
            width: 48,
            height: 48,

            alignment: Alignment.center,

            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(12),
            ),

            child: FertilizerBag(
              name: product.name,
              grade: product.grade,
              color: color,
            ),
          ),

          const SizedBox(width: 10),

          // PRODUCT NAME AND PROGRESS

          Expanded(
            flex: 5,

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  product.name,

                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  'NPK ${product.grade}',

                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 7),

                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0,
                    end: share.clamp(
                      0.0,
                      1.0,
                    ).toDouble(),
                  ),

                  duration:
                      const Duration(milliseconds: 600),

                  builder: (context, value, child) {
                    return ClipRRect(
                      borderRadius:
                          BorderRadius.circular(10),

                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 5,
                        color: color,
                        backgroundColor:
                            color.withValues(alpha: .10),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // QUANTITY IN KG

          Expanded(
            flex: 4,

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.end,

              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0,
                    end: product.kg,
                  ),

                  duration:
                      const Duration(milliseconds: 600),

                  builder: (context, value, child) {
                    return FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,

                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  value.toStringAsFixed(2),

                              style: TextStyle(
                                color: context.primaryTextColor,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.6,
                              ),
                            ),

                            TextSpan(
                              text: ' kg',

                              style: TextStyle(
                                color: context.secondaryTextColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 3),

                Text(
                  '${(share * 100).toStringAsFixed(1)}% of total',

                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// COMPACT NUTRIENT BALANCE TABLE
// ==========================================================

class BalanceCard extends StatelessWidget {
  const BalanceCard(
    this.result, {
    super.key,
  });

  final FertilizerResult result;

  @override
  Widget build(BuildContext context) {
    final statusColor = result.balanced
        ? _successColor(context)
        : _warningColor(context);

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER

          Row(
            children: [
              Icon(
                Icons.monitor_heart_outlined,
                color: context.primaryColor,
                size: 20,
              ),

              SizedBox(width: 7),

              Expanded(
                child: Text(
                  'Nutrient balance',
                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              Text(
                'kg',
                style: TextStyle(
                  color: context.secondaryTextColor,
                  fontSize: 11,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // TABLE HEADER

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 9,
            ),

            decoration: BoxDecoration(
              color: context.appColors.surfaceContainer,
              borderRadius: BorderRadius.circular(9),
            ),

            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    'Nutrient',
                    style: TextStyle(
                      color: context.secondaryTextColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                Expanded(
                  flex: 3,
                  child: Text(
                    'Required',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: context.secondaryTextColor,
                      fontSize: 10,
                    ),
                  ),
                ),

                Expanded(
                  flex: 3,
                  child: Text(
                    'Supplied',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: context.secondaryTextColor,
                      fontSize: 10,
                    ),
                  ),
                ),

                SizedBox(width: 25),
              ],
            ),
          ),

          // NUTRIENT ROWS

          for (
            int i = 0;
            i < result.nutrients.length;
            i++
          ) ...[
            _nutrientRow(
              context,
              result.nutrients[i],
              fertilizerProductColor(context, i),
            ),

            if (i != result.nutrients.length - 1)
              Divider(
                height: 1,
                color: context.borderColor,
              ),
          ],

          const SizedBox(height: 8),

          // RESULT STATUS

          Container(
            padding: const EdgeInsets.all(9),

            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: .075),
              borderRadius: BorderRadius.circular(10),
            ),

            child: Row(
              children: [
                Icon(
                  result.balanced
                      ? Icons.verified_outlined
                      : Icons.warning_amber_rounded,

                  size: 19,
                  color: statusColor,
                ),

                const SizedBox(width: 7),

                Expanded(
                  child: Text(
                    result.balanced
                        ? 'All entered NPK targets balanced'
                        : 'Excess nitrogen detected. '
                            'Change fertilizer combination before use.',

                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _nutrientRow(
    BuildContext context,
    NutrientBalance nutrient,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 11,
        horizontal: 5,
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Expanded(
                flex: 4,

                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,

                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),

                    const SizedBox(width: 5),

                    Expanded(
                      child: Text(
                        nutrient.name,

                        style: TextStyle(
                          color: context.primaryTextColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                flex: 3,

                child: Text(
                  nutrient.requiredKg.toStringAsFixed(2),
                  textAlign: TextAlign.end,

                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              Expanded(
                flex: 3,

                child: Text(
                  nutrient.suppliedKg.toStringAsFixed(2),

                  textAlign: TextAlign.end,

                  style: TextStyle(
                    color: nutrient.balanced
                        ? _successColor(context)
                        : _warningColor(context),

                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              const SizedBox(width: 7),

              Icon(
                nutrient.balanced
                    ? Icons.check_circle_outline_rounded
                    : Icons.warning_amber_rounded,

                color: nutrient.balanced
                    ? _successColor(context)
                    : _warningColor(context),

                size: 17,
              ),
            ],
          ),

          if (!nutrient.balanced) ...[
            const SizedBox(height: 5),

            Text(
              '${nutrient.difference > 0 ? 'Excess' : 'Deficit'}: '
              '${kg(nutrient.difference.abs())}',

              style: TextStyle(
                color: _warningColor(context),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}