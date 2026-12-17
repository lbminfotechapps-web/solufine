import 'package:equatable/equatable.dart';

// =========================================================
// LAND AREA UNIT
// =========================================================

enum AreaUnit {
  acre('Acre', 0.40468564224),
  hectare('Hectare', 1.0),
  guntha('Guntha', 0.010117141056);

  const AreaUnit(this.label, this.hectares);

  final String label;
  final double hectares;
}

// =========================================================
// FERTILIZER INPUT
// =========================================================

class FertilizerInput extends Equatable {
  const FertilizerInput({
    required this.crop,
    required this.area,
    required this.unit,
    required this.n,
    required this.p,
    required this.k,
  });

  final String crop;
  final double area;
  final AreaUnit unit;

  // Nitrogen in kg/hectare
  final double n;

  // Phosphate (P2O5) in kg/hectare
  final double p;

  // Potash (K2O) in kg/hectare
  final double k;

  double get hectares => area * unit.hectares;

  @override
  List<Object?> get props => [
        crop,
        area,
        unit,
        n,
        p,
        k,
      ];
}

// =========================================================
// FERTILIZER QUANTITY
// =========================================================

class FertilizerQuantity extends Equatable {
  const FertilizerQuantity(
    this.name,
    this.grade,
    this.kg,
  );

  final String name;
  final String grade;
  final double kg;

  @override
  List<Object?> get props => [
        name,
        grade,
        kg,
      ];
}

// =========================================================
// NUTRIENT BALANCE
// =========================================================

class NutrientBalance extends Equatable {
  const NutrientBalance(
    this.name,
    this.requiredKg,
    this.suppliedKg,
  );

  final String name;
  final double requiredKg;
  final double suppliedKg;

  double get difference =>
      suppliedKg - requiredKg;

  bool get balanced =>
      difference.abs() < 0.000001;

  bool get hasExcess =>
      difference > 0.000001;

  bool get hasDeficit =>
      difference < -0.000001;

  @override
  List<Object?> get props => [
        name,
        requiredKg,
        suppliedKg,
      ];
}

// =========================================================
// FERTILIZER RESULT
// =========================================================

class FertilizerResult extends Equatable {
  FertilizerResult(
    this.input,
    List<FertilizerQuantity> products,
    List<NutrientBalance> nutrients,
  )   : products = List.unmodifiable(products),
        nutrients = List.unmodifiable(nutrients);

  final FertilizerInput input;

  final List<FertilizerQuantity> products;

  final List<NutrientBalance> nutrients;

  double get totalKg => products.fold<double>(
        0.0,
        (sum, product) => sum + product.kg,
      );

  double get totalRequiredNutrients =>
      nutrients.fold<double>(
        0.0,
        (sum, nutrient) =>
            sum + nutrient.requiredKg,
      );

  bool get balanced =>
      nutrients.every((item) => item.balanced);

  @override
  List<Object?> get props => [
        input,
        products,
        nutrients,
      ];
}