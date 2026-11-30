import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/foundation.dart';

import '../../domain/usecases/get_quiz_questions_usecase.dart';
import '../../domain/usecases/submit_quiz_usecase.dart';

import 'quiz_event.dart';
import 'quiz_state.dart';
import '../../domain/usecases/get_submitted_quiz_usecase.dart';

class QuizBloc extends Bloc<QuizEvent, QuizState> {

  final GetQuizQuestionsUseCase getQuizQuestionsUseCase;
  final SubmitQuizUseCase submitQuizUseCase;
  final GetSubmittedQuizUseCase getSubmittedQuizUseCase;

  QuizBloc({
    required this.getQuizQuestionsUseCase,
    required this.submitQuizUseCase,
    required this.getSubmittedQuizUseCase,
  }) : super(const QuizState()) {

    // REGISTER BOTH EVENTS
    on<GetQuizQuestionsEvent>(_onGetQuizQuestions);
    on<SubmitQuizEvent>(_onSubmitQuiz);
    on<GetSubmittedQuizEvent>(_onGetSubmittedQuiz);
  }

  // =================================================
  // GET QUIZ QUESTIONS
  // =================================================

  Future<void> _onGetQuizQuestions(
    GetQuizQuestionsEvent event,
    Emitter<QuizState> emit,
  ) async {

    if (state.submitStatus == QuizStatus.loading) return;

    try {
      emit(
        const QuizState(
          status: QuizStatus.loading,
        ),
      );

      final response = await getQuizQuestionsUseCase(
        event.articleId,
      );

      if (response.status) {

        emit(
          state.copyWith(
            status: QuizStatus.success,
            quizResponse: response,
            errorMessage: '',
          ),
        );

      } else {

        emit(
          state.copyWith(
            status: QuizStatus.failure,
            errorMessage: response.message,
          ),
        );
      }

    } catch (e, stackTrace) {

      debugPrint('GET QUIZ ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      emit(
        state.copyWith(
          status: QuizStatus.failure,
          errorMessage: 'Unable to load quiz questions.',
        ),
      );
    }
  }

  // =================================================
  // SUBMIT QUIZ
  // =================================================

  Future<void> _onSubmitQuiz(
    SubmitQuizEvent event,
    Emitter<QuizState> emit,
  ) async {

    // Prevent duplicate submission
    if (state.submitStatus == QuizStatus.loading ||
        state.submitStatus == QuizStatus.success) {
      return;
    }

    try {

      // STEP 1: Show submit button loader
      emit(
        state.copyWith(
          submitStatus: QuizStatus.loading,
          submitErrorMessage: '',
        ),
      );

      // STEP 2: Call Submit Quiz UseCase
      final response = await submitQuizUseCase(
        loginUserId: event.loginUserId,
        articleId: event.articleId,
        quizName: event.quizName,
        quizArr: event.quizArr,
      );

      // STEP 3: Handle API response
      if (response.status && response.result != null) {

        emit(
          state.copyWith(
            submitStatus: QuizStatus.success,
            submitQuizResponse: response,
            submitErrorMessage: '',
          ),
        );

      } else {

        emit(
          state.copyWith(
            submitStatus: QuizStatus.failure,
            submitErrorMessage: response.status
                ? 'Quiz response does not contain result details.'
                : response.message.isNotEmpty
                    ? response.message
                    : 'Unable to submit quiz.',
          ),
        );
      }

    } catch (e, stackTrace) {

      debugPrint('SUBMIT QUIZ ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      emit(
        state.copyWith(
          submitStatus: QuizStatus.failure,
          submitErrorMessage:
              'Unable to submit quiz. Please try again.',
        ),
      );
    }
  }

  Future<void> _onGetSubmittedQuiz(
  GetSubmittedQuizEvent event,
  Emitter<QuizState> emit,
) async {

  if (state.submittedQuizStatus == QuizStatus.loading) {
    return;
  }

  try {

    // STEP 1: LOADING
    emit(
      state.copyWith(
        submittedQuizStatus: QuizStatus.loading,
        submittedQuizErrorMessage: '',
      ),
    );

    // STEP 2: CALL USECASE
    final response = await getSubmittedQuizUseCase(
      loginUserId: event.loginUserId,
      articleId: event.articleId,
    );

    // STEP 3: HANDLE RESPONSE
    if (response.status) {

      emit(
        state.copyWith(
          submittedQuizStatus: QuizStatus.success,
          submittedQuizResponse: response,
          submittedQuizErrorMessage: '',
        ),
      );

    } else {

      emit(
        state.copyWith(
          submittedQuizStatus: QuizStatus.failure,
          submittedQuizErrorMessage:
              response.message.isNotEmpty
                  ? response.message
                  : 'Unable to load submitted quizzes',
        ),
      );
    }

  } catch (e, stackTrace) {

    debugPrint('GET SUBMITTED QUIZ ERROR: $e');
    debugPrintStack(stackTrace: stackTrace);

    emit(
      state.copyWith(
        submittedQuizStatus: QuizStatus.failure,
        submittedQuizErrorMessage:
            'Unable to load submitted quizzes. Please try again.',
      ),
    );
  }
}
}