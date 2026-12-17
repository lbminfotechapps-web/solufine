import 'dart:math' as math;

import '../domain/fertilizer_models.dart';

class FertilizerCalculatorService {
  // =======================================================
  // FERTILIZER COMPOSITION
  // =======================================================

  static const double ureaNitrogen = 0.46;

  static const double dapNitrogen = 0.18;

  static const double dapPhosphate = 0.46;

  static const double mopPotash = 0.60;

  // =======================================================
  // CALCULATE FERTILIZER
  // =======================================================

  FertilizerResult calculate(
    FertilizerInput input,
  ) {
    // STEP 1: VALIDATION

    if (!input.area.isFinite ||
        input.area <= 0) {
      throw ArgumentError(
        'Please enter a valid land area.',
      );
    }

    if ([input.n, input.p, input.k].any(
      (value) => !value.isFinite || value < 0,
    )) {
      throw ArgumentError(
        'Please enter valid nutrient requirements.',
      );
    }

    // STEP 2: CONVERT LAND AREA TO HECTARE

    final hectare = input.hectares;

    // STEP 3: TOTAL REQUIRED NUTRIENTS IN KG

    final requiredN = input.n * hectare;

    final requiredP = input.p * hectare;

    final requiredK = input.k * hectare;

    // STEP 4: CALCULATE DAP QUANTITY

    final dapKg = requiredP / dapPhosphate;

    // STEP 5: NITROGEN SUPPLIED BY DAP

    final nitrogenFromDap =
        dapKg * dapNitrogen;

    // STEP 6: REMAINING NITROGEN

    final remainingNitrogen = math.max(
      0.0,
      requiredN - nitrogenFromDap,
    );

    // STEP 7: CALCULATE UREA

    final ureaKg =
        remainingNitrogen / ureaNitrogen;

    // STEP 8: CALCULATE MOP

    final mopKg = requiredK / mopPotash;

    // STEP 9: TOTAL NUTRIENTS SUPPLIED

    final suppliedN =
        (ureaKg * ureaNitrogen) +
        (dapKg * dapNitrogen);

    final suppliedP =
        dapKg * dapPhosphate;

    final suppliedK =
        mopKg * mopPotash;

    // PREVENT NUMERIC OVERFLOW

    if ([
      requiredN,
      requiredP,
      requiredK,
      ureaKg,
      dapKg,
      mopKg,
      suppliedN,
      suppliedP,
      suppliedK,
      ureaKg + dapKg + mopKg,
    ].any((value) => !value.isFinite)) {
      throw ArgumentError(
        'Entered values are too large.',
      );
    }

    // STEP 10: CREATE FERTILIZER RESULT

    return FertilizerResult(
      input,
      [
        FertilizerQuantity(
          'Urea',
          '46-0-0',
          ureaKg,
        ),
        FertilizerQuantity(
          'DAP',
          '18-46-0',
          dapKg,
        ),
        FertilizerQuantity(
          'MOP',
          '0-0-60',
          mopKg,
        ),
      ],
      [
        NutrientBalance(
          'Nitrogen (N)',
          requiredN,
          suppliedN,
        ),
        NutrientBalance(
          'Phosphate (P2O5)',
          requiredP,
          suppliedP,
        ),
        NutrientBalance(
          'Potash (K2O)',
          requiredK,
          suppliedK,
        ),
      ],
    );
  }
}