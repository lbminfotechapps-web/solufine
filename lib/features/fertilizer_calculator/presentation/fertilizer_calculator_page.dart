import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import 'package:solufine/core/di/fertilizer_di.dart';
import 'package:solufine/core/theme/app_theme_context.dart';

import '../domain/fertilizer_models.dart';
import '../services/fertilizer_pdf_service.dart';
import 'fertilizer_bloc.dart';
import 'fertilizer_widgets.dart';

// ==========================================================
// MAIN PAGE
// ==========================================================

class FertilizerCalculatorPage extends StatelessWidget {
  const FertilizerCalculatorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _FertilizerEntry();
  }
}

// ==========================================================
// DEPENDENCY INITIALIZATION
// ==========================================================

class _FertilizerEntry extends StatefulWidget {
  const _FertilizerEntry();

  @override
  State<_FertilizerEntry> createState() =>
      _FertilizerEntryState();
}

class _FertilizerEntryState
    extends State<_FertilizerEntry> {

  late final Future<void> _initialization;

  @override
  void initState() {
    super.initState();

    _initialization = initFertilizerDi();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Fertilizer Calculator'),
            ),

            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),

                child: Text(
                  'Unable to initialize calculator: '
                  '${snapshot.error}',
                ),
              ),
            ),
          );
        }

        if (snapshot.connectionState !=
            ConnectionState.done) {
          return Scaffold(
            body: Center(
              child: CircularProgressIndicator(
                color: context.primaryColor,
              ),
            ),
          );
        }

        return BlocProvider<FertilizerBloc>(
          create: (_) => GetIt.I<FertilizerBloc>(),

          child: const _CalculatorView(),
        );
      },
    );
  }
}

// ==========================================================
// CALCULATOR VIEW
// ==========================================================

class _CalculatorView extends StatefulWidget {
  const _CalculatorView();

  @override
  State<_CalculatorView> createState() =>
      _CalculatorViewState();
}

class _CalculatorViewState
    extends State<_CalculatorView> {

  // ========================================================
  // KEYS
  // ========================================================

  final _formKey = GlobalKey<FormState>();

  final _resultKey = GlobalKey();

  // ========================================================
  // CONTROLLERS
  // ========================================================

  final _areaController =
      TextEditingController(text: '1');

  final _nitrogenController =
      TextEditingController(text: '100');

  final _phosphateController =
      TextEditingController(text: '50');

  final _potashController =
      TextEditingController(text: '50');

  // ========================================================
  // DEFAULT VALUES
  // ========================================================

  String _selectedCrop = 'Grapes';

  AreaUnit _selectedUnit = AreaUnit.acre;

  bool _isSharing = false;

  // ========================================================
  // EXISTING CROP MASTER
  // ========================================================

  final Map<String, String> crops = const {
    'Grapes': '🍇',
    'Tomato': '🍅',
    'Onion': '🧅',
    'Wheat': '🌾',
    'Maize': '🌽',
    'Cotton': '🌱',
    'Sugarcane': '🌿',
    'Pomegranate': '🌱',
    'Banana': '🍌',
    'Mango': '🥭',
    'Potato': '🥔',
    'Rice': '🌾',
    'Other': '🌱',
  };

  // ========================================================
  // DISPOSE
  // ========================================================

  @override
  void dispose() {
    _areaController.dispose();

    _nitrogenController.dispose();

    _phosphateController.dispose();

    _potashController.dispose();

    super.dispose();
  }

  // ========================================================
  // INVALIDATE OLD RESULT
  // ========================================================

  void _invalidateResult() {
    context.read<FertilizerBloc>().add(
      const ResetFertilizer(),
    );
  }

  // ========================================================
  // RESET
  // ========================================================

  void _reset() {
    FocusScope.of(context).unfocus();

    _formKey.currentState?.reset();

    setState(() {
      _selectedCrop = 'Grapes';

      _selectedUnit = AreaUnit.acre;

      _areaController.text = '1';

      _nitrogenController.text = '100';

      _phosphateController.text = '50';

      _potashController.text = '50';
    });

    _invalidateResult();
  }

  // ========================================================
  // CALCULATION - EXISTING LOGIC
  // ========================================================

  void _calculate() {
    final valid =
        _formKey.currentState?.validate() ?? false;

    if (!valid) return;

    FocusScope.of(context).unfocus();

    final input = FertilizerInput(
      crop: _selectedCrop,

      area: double.parse(
        _areaController.text,
      ),

      unit: _selectedUnit,

      n: double.parse(
        _nitrogenController.text,
      ),

      p: double.parse(
        _phosphateController.text,
      ),

      k: double.parse(
        _potashController.text,
      ),
    );

    context.read<FertilizerBloc>().add(
      CalculateFertilizer(input),
    );
  }

  // ========================================================
  // PDF SHARING - EXISTING LOGIC
  // ========================================================

  Future<void> _sharePdf(
    FertilizerResult result,
  ) async {
    if (_isSharing) return;

    setState(() {
      _isSharing = true;
    });

    try {
      await GetIt.I<FertilizerPdfService>()
          .share(result);

    } catch (error) {
      debugPrint(
        'Fertilizer PDF error: $error',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to share PDF. Please try again.',
            ),
          ),
        );
      }

    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  // ========================================================
  // AUTO SCROLL
  // ========================================================

  void _scrollToResult() {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) {
        if (!mounted) return;

        final resultContext =
            _resultKey.currentContext;

        if (resultContext != null) {
          Scrollable.ensureVisible(
            resultContext,

            duration: const Duration(
              milliseconds: 450,
            ),

            curve: Curves.easeOutCubic,

            alignment: 0.02,
          );
        }
      },
    );
  }

  // ========================================================
  // MAIN BUILD
  // ========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,

      appBar: _buildAppBar(),

      body: BlocConsumer<
          FertilizerBloc,
          FertilizerState>(

        listener: (context, state) {
          if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state.error!,
                  style: TextStyle(color: context.appColors.onError),
                ),
                backgroundColor: context.appColors.error,
              ),
            );
          }

          if (state.result != null) {
            _scrollToResult();
          }
        },

        builder: (context, state) {
          return SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,

              padding: const EdgeInsets.fromLTRB(
                12,
                6,
                12,
                16,
              ),

              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 700,
                  ),

                  child: Form(
                    key: _formKey,

                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      children: [
                        // COMPACT HEADER

                        const FarmHero(),

                        const SizedBox(height: 12),

                        // FARM DETAILS

                        _buildFarmInformation(),

                        const SizedBox(height: 10),

                        // NPK INPUTS

                        _buildNutrientInputs(),

                        const SizedBox(height: 10),

                        // CALCULATE BUTTON

                        _buildCalculateButton(),

                        // RESULT

                        if (state.result != null)
                          _buildResult(state.result!),

                        const SizedBox(height: 16),

                        // FOOTER

                        _buildFooter(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ========================================================
  // APP BAR
  // ========================================================

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      elevation: 0,

      toolbarHeight: 60,

      surfaceTintColor: Colors.transparent,

      titleSpacing: 0,

      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            'Fertilizer Calculator',

            style: TextStyle(
              color: context.appThemeData.appBarTheme.foregroundColor,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -.4,
            ),
          ),

          const SizedBox(height: 2),

          Text(
            'Smart crop nutrition',

            style: TextStyle(
              color: context.appThemeData.appBarTheme.foregroundColor,
              fontSize: 11,
            ),
          ),
        ],
      ),

      actions: [
        Container(
          margin: const EdgeInsets.only(
            right: 12,
          ),

          decoration: BoxDecoration(
            color: context.cardBackgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: context.borderColor,
            ),
          ),

          child: IconButton(
            tooltip: 'Reset calculator',

            onPressed: _reset,

            icon: Icon(
              Icons.refresh_rounded,
              color: context.primaryColor,
              size: 21,
            ),
          ),
        ),
      ],
    );
  }

  // ========================================================
  // COMMON CARD HEADER
  // ========================================================

  Widget _cardHeader({
    required IconData icon,
    required String title,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          color: context.primaryColor,
          size: 19,
        ),

        const SizedBox(width: 7),

        Expanded(
          child: Text(
            title,

            style: TextStyle(
              color: context.primaryTextColor,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),

        if (trailing != null)
          trailing,
      ],
    );
  }

  // ========================================================
  // COMPACT FARM INFORMATION
  // ========================================================

  Widget _buildFarmInformation() {
    final area =
        double.tryParse(_areaController.text);

    final convertedArea = area == null
        ? null
        : area * _selectedUnit.hectares;

    final double? hectares =
        area != null &&
        area.isFinite &&
        area >= 0 &&
        convertedArea != null &&
        convertedArea.isFinite
            ? convertedArea
            : null;

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          _cardHeader(
            icon: Icons.landscape_outlined,

            title: 'Farm details',

            trailing: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 5,
              ),

              decoration: BoxDecoration(
                color: context.appColors.primaryContainer,
                borderRadius: BorderRadius.circular(7),
              ),

              child: Text(
                '${hectares?.toStringAsFixed(4) ?? "--"} ha',

                style: TextStyle(
                  color: context.primaryColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // CROP DROPDOWN

          Row(
            children: [
              Container(
                width: 46,
                height: 46,

                alignment: Alignment.center,

                decoration: BoxDecoration(
                  color: context.appColors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),

                child: Text(
                  crops[_selectedCrop] ?? '🌱',

                  style: const TextStyle(
                    fontSize: 26,
                  ),
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedCrop,

                  isExpanded: true,

                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: context.primaryColor,
                  ),

                  decoration: const InputDecoration(
                    labelText: 'Select crop',
                  ),

                  items: crops.keys.map(
                    (crop) {
                      return DropdownMenuItem<String>(
                        value: crop,

                        child: Text(
                          crop,

                          style: TextStyle(
                            color: context.primaryTextColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ).toList(),

                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _selectedCrop = value;
                    });

                    _invalidateResult();
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            'Land area',

            style: TextStyle(
              color: context.secondaryTextColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          // RESPONSIVE AREA AND UNIT SELECTION

          LayoutBuilder(
            builder: (context, constraints) {
              final areaInput = _buildAreaInput();

              final unitSelector = _buildUnitSelector();

              if (constraints.maxWidth < 300) {
                return Column(
                  children: [
                    areaInput,

                    const SizedBox(height: 8),

                    unitSelector,
                  ],
                );
              }

              return Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  SizedBox(
                    width: 80,
                    child: areaInput,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: unitSelector,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ========================================================
  // LAND AREA INPUT
  // ========================================================

  Widget _buildAreaInput() {
    return TextFormField(
      controller: _areaController,

      keyboardType:
          const TextInputType.numberWithOptions(
        decimal: true,
      ),

      textAlign: TextAlign.center,

      style: TextStyle(
        color: context.primaryTextColor,
        fontSize: 17,
        fontWeight: FontWeight.w800,
      ),

      decoration: const InputDecoration(
        hintText: 'Area',

        contentPadding: EdgeInsets.symmetric(
          horizontal: 5,
          vertical: 13,
        ),
      ),

      onChanged: (_) {
        setState(() {});

        _invalidateResult();
      },

      validator: (value) {
        final area = double.tryParse(value ?? '');

        if (area == null ||
            !area.isFinite ||
            area <= 0) {
          return 'Invalid';
        }

        return null;
      },
    );
  }

  // ========================================================
  // MODERN AREA UNIT SELECTOR
  // ========================================================

  Widget _buildUnitSelector() {
    return Container(
      padding: const EdgeInsets.all(3),

      decoration: BoxDecoration(
        color: context.appColors.surfaceContainer,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(
          color: context.borderColor,
        ),
      ),

      child: Row(
        children: AreaUnit.values.map(
          (unit) {
            final selected =
                _selectedUnit == unit;

            return Expanded(
              child: Semantics(
                button: true,
                selected: selected,

                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,

                  onTap: () {
                    if (_selectedUnit == unit) return;

                    setState(() {
                      _selectedUnit = unit;
                    });

                    _invalidateResult();
                  },

                  child: AnimatedContainer(
                    duration: const Duration(
                      milliseconds: 200,
                    ),

                    curve: Curves.easeInOut,

                    constraints: const BoxConstraints(
                      minHeight: 40,
                    ),

                    alignment: Alignment.center,

                    decoration: BoxDecoration(
                      color: selected
                          ? context.primaryColor
                          : Colors.transparent,

                      borderRadius:
                          BorderRadius.circular(9),
                    ),

                    child: Padding(
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 3,
                      ),

                      child: FittedBox(
                        fit: BoxFit.scaleDown,

                        child: Text(
                          unit.label,

                          style: TextStyle(
                            color: selected
                                ? context.onPrimaryColor
                                : context.secondaryTextColor,

                            fontSize: 11,

                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ).toList(),
      ),
    );
  }

  // ========================================================
  // COMPACT NPK CARD
  // ========================================================

  Widget _buildNutrientInputs() {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          _cardHeader(
            icon: Icons.science_outlined,

            title: 'Nutrient targets',

            trailing: Text(
              'kg/ha',

              style: TextStyle(
                color: context.secondaryTextColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(height: 10),



          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Expanded(
                child: NutrientInputCard(
                  // symbol: 'N',
                   label: 'Nitrogen',

                  color: fertilizerProductColor(context, 0),

                  controller: _nitrogenController,

                  onChanged: (_) {
                    _invalidateResult();
                  },
                ),
              ),

              const SizedBox(width: 7),

              Expanded(
                child: NutrientInputCard(
                  // symbol: 'P₂O₅',
                 label: 'Phosphate',

                  color: fertilizerProductColor(context, 1),

                  controller: _phosphateController,

                  onChanged: (_) {
                    _invalidateResult();
                  },
                ),
              ),

              const SizedBox(width: 7),

              Expanded(
                child: NutrientInputCard(
                //  symbol: 'K₂O',

                  label: 'Potash',

                  color: fertilizerProductColor(context, 2),

                  controller: _potashController,

                  onChanged: (_) {
                    _invalidateResult();
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // COMPACT INFORMATION NOTE

          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Icon(
                Icons.info_outline_rounded,
                color: context.secondaryTextColor,
                size: 14,
              ),

              SizedBox(width: 5),

              Expanded(
                child: Text(
                  'Use verified crop or soil-test NPK targets. '
                  'Default values are examples.',

                  style: TextStyle(
                    color: context.secondaryTextColor,
                    fontSize: 10,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ========================================================
  // MODERN CALCULATE BUTTON
  // ========================================================

  Widget _buildCalculateButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,

      child: FilledButton(
        onPressed: _calculate,

        style: FilledButton.styleFrom(
          backgroundColor: context.primaryColor,
          foregroundColor: context.onPrimaryColor,

          elevation: 0,

          padding: const EdgeInsets.symmetric(
            horizontal: 14,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),

        child: const Row(
          children: [
            Icon(
              Icons.calculate_outlined,
              size: 22,
            ),

            SizedBox(width: 9),

            Expanded(
              child: Text(
                'Calculate Fertilizer',

                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            Icon(
              Icons.arrow_forward_rounded,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  // ========================================================
  // SPACE OPTIMIZED RESULT SECTION
  // ========================================================

  Widget _buildResult(
    FertilizerResult result,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        const SizedBox(height: 16),

        // SECTION HEADING

        SectionHeading(
          '03',
          'Calculation result',

          key: _resultKey,
        ),

        const SizedBox(height: 9),

        // TOTAL KG

        TotalCard(result),

        const SizedBox(height: 10),

        // ALL FERTILIZERS INSIDE ONE PANEL

        Panel(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              _cardHeader(
                icon: Icons.inventory_2_outlined,

                title: 'Fertilizer breakdown',

                trailing: Text(
                  'Weight',

                  style: TextStyle(
                    color: context.secondaryTextColor,
                    fontSize: 11,
                  ),
                ),
              ),

              const SizedBox(height: 4),

              for (
                int i = 0;
                i < result.products.length;
                i++
              ) ...[
                ProductCard(
                  result.products[i],

                  result.totalKg,

                  fertilizerProductColor(context, i),
                ),

                if (i != result.products.length - 1)
                  Divider(
                    height: 1,
                    color: context.borderColor,
                  ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 10),

        // NUTRIENT BALANCE

        BalanceCard(result),

        const SizedBox(height: 10),

        // SHARE REPORT

        _buildShareButton(result),
      ],
    );
  }

  // ========================================================
  // SHARE PDF BUTTON
  // ========================================================

  Widget _buildShareButton(
    FertilizerResult result,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 48,

      child: OutlinedButton.icon(
        onPressed: _isSharing
            ? null
            : () => _sharePdf(result),

        icon: _isSharing
            ? SizedBox(
                width: 17,
                height: 17,

                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.primaryColor,
                ),
              )
            : const Icon(
                Icons.picture_as_pdf_outlined,
                size: 20,
              ),

        label: Text(
          _isSharing
              ? 'Preparing report...'
              : 'Share PDF Report',

          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),

        style: OutlinedButton.styleFrom(
          foregroundColor: context.primaryColor,

          backgroundColor: context.cardBackgroundColor,

          side: BorderSide(
            color: context.primaryColor,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }

  // ========================================================
  // COMPACT FOOTER
  // ========================================================

  Widget _buildFooter() {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.eco_outlined,
            size: 15,
            color: context.secondaryTextColor,
          ),

          SizedBox(width: 5),

          Flexible(
            child: Text(
              'Solufine Smart Agriculture',

              style: TextStyle(
                color: context.secondaryTextColor,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}