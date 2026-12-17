import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/fertilizer_models.dart';
import '../services/fertilizer_calculator_service.dart';

// =========================================================
// EVENTS
// =========================================================

abstract class FertilizerEvent extends Equatable {
  const FertilizerEvent();

  @override
  List<Object?> get props => [];
}

// CALCULATE EVENT

class CalculateFertilizer extends FertilizerEvent {
  const CalculateFertilizer(this.input);

  final FertilizerInput input;

  @override
  List<Object?> get props => [input];
}

// RESET EVENT

class ResetFertilizer extends FertilizerEvent {
  const ResetFertilizer();
}

// =========================================================
// STATE
// =========================================================

class FertilizerState extends Equatable {
  const FertilizerState({
    this.result,
    this.error,
  });

  final FertilizerResult? result;

  final String? error;

  bool get hasResult => result != null;

  bool get hasError => error != null;

  @override
  List<Object?> get props => [
        result,
        error,
      ];
}

// =========================================================
// BLOC
// =========================================================

class FertilizerBloc
    extends Bloc<FertilizerEvent, FertilizerState> {
  final FertilizerCalculatorService service;

  FertilizerBloc(this.service)
      : super(const FertilizerState()) {
    on<CalculateFertilizer>(_calculate);

    on<ResetFertilizer>(_reset);
  }

  void _calculate(
    CalculateFertilizer event,
    Emitter<FertilizerState> emit,
  ) {
    try {
      final result =
          service.calculate(event.input);

      emit(
        FertilizerState(
          result: result,
        ),
      );
    } on ArgumentError catch (error) {
      emit(
        FertilizerState(
          error: error.message.toString(),
        ),
      );
    }
  }

  void _reset(
    ResetFertilizer event,
    Emitter<FertilizerState> emit,
  ) {
    emit(const FertilizerState());
  }
}