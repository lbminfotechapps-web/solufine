import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/remark_ai_request_entity.dart';
import '../../domain/repositories/remark_ai_repository.dart';
import '../../domain/usecases/generate_remark_ai_usecase.dart';

import 'remark_ai_event.dart';
import 'remark_ai_state.dart';

class RemarkAiBloc
    extends Bloc<RemarkAiEvent, RemarkAiState> {
  final GenerateRemarkAiUseCase generateRemarkAiUseCase;

  RemarkAiBloc(
    this.generateRemarkAiUseCase,
  ) : super(const RemarkAiState()) {
    on<GenerateRemarkAiEvent>(_generateRemark);

    on<ResetRemarkAiEvent>((event, emit) {
      if (state.status == RemarkAiStatus.loading) {
        return;
      }

      emit(const RemarkAiState());
    });
  }

  Future<void> _generateRemark(
    GenerateRemarkAiEvent event,
    Emitter<RemarkAiState> emit,
  ) async {
    // Prevent duplicate API calls.
    if (state.status == RemarkAiStatus.loading) {
      return;
    }

    emit(
      const RemarkAiState(
        status: RemarkAiStatus.loading,
      ),
    );

    try {
      final request = RemarkAiRequestEntity(
        text: event.text,
        action: event.action,
        targetLanguage: event.targetLanguage,
        maxLength: event.maxLength,
      );

      final result =
          await generateRemarkAiUseCase(request);

      if (emit.isDone) return;

      emit(
        RemarkAiState(
          status: RemarkAiStatus.success,
          generatedRemark: result.text,
        ),
      );
    } on RemarkAiException catch (e) {
      if (emit.isDone) return;

      emit(
        RemarkAiState(
          status: RemarkAiStatus.failure,
          errorMessage: e.message,
        ),
      );
    } catch (e) {
      if (emit.isDone) return;

      emit(
        const RemarkAiState(
          status: RemarkAiStatus.failure,
          errorMessage:
              'Unable to generate remark. Please try again.',
        ),
      );
    }
  }
}