import 'package:solufine/core/di/auth_di.dart';

import 'package:solufine/features/fertilizer_calculator/services/fertilizer_calculator_service.dart';

import 'package:solufine/features/fertilizer_calculator/services/fertilizer_pdf_service.dart';

import 'package:solufine/features/fertilizer_calculator/presentation/fertilizer_bloc.dart';

Future<void> initFertilizerDi() async {

  // ==========================================================
  // CALCULATOR SERVICE
  // ==========================================================

  if (!sl.isRegistered<FertilizerCalculatorService>()) {

    sl.registerLazySingleton<FertilizerCalculatorService>(
      () => FertilizerCalculatorService(),
    );
  }

  // ==========================================================
  // PDF SERVICE
  // ==========================================================

  if (!sl.isRegistered<FertilizerPdfService>()) {

    sl.registerLazySingleton<FertilizerPdfService>(
      () => FertilizerPdfService(),
    );
  }

  // ==========================================================
  // BLOC
  // ==========================================================

  if (!sl.isRegistered<FertilizerBloc>()) {

    sl.registerFactory<FertilizerBloc>(
      () => FertilizerBloc(
        sl<FertilizerCalculatorService>(),
      ),
    );
  }
}