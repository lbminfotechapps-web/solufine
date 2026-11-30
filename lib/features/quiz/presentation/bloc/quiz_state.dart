import 'package:equatable/equatable.dart';

import '../../domain/entities/quiz_response_entity.dart';
import '../../domain/entities/submit_quiz_entity.dart';
import '../../domain/entities/submitted_quiz_entity.dart';

enum QuizStatus {
  initial,
  loading,
  success,
  failure,
}

class QuizState extends Equatable {

  // GET QUIZ QUESTIONS
  final QuizStatus status;
  final QuizResponseEntity? quizResponse;
  final String errorMessage;

  // SUBMIT QUIZ
  final QuizStatus submitStatus;
  final SubmitQuizEntity? submitQuizResponse;
  final String submitErrorMessage;

  // GET SUBMITTED QUIZ
  final QuizStatus submittedQuizStatus;
  final SubmittedQuizResponseEntity? submittedQuizResponse;
  final String submittedQuizErrorMessage;

  const QuizState({

    // GET QUESTIONS
    this.status = QuizStatus.initial,
    this.quizResponse,
    this.errorMessage = '',

    // SUBMIT QUIZ
    this.submitStatus = QuizStatus.initial,
    this.submitQuizResponse,
    this.submitErrorMessage = '',

    // GET SUBMITTED QUIZ
    this.submittedQuizStatus = QuizStatus.initial,
    this.submittedQuizResponse,
    this.submittedQuizErrorMessage = '',
  });

  QuizState copyWith({

    // GET QUESTIONS
    QuizStatus? status,
    QuizResponseEntity? quizResponse,
    String? errorMessage,

    // SUBMIT QUIZ
    QuizStatus? submitStatus,
    SubmitQuizEntity? submitQuizResponse,
    String? submitErrorMessage,

    // GET SUBMITTED QUIZ
    QuizStatus? submittedQuizStatus,
    SubmittedQuizResponseEntity? submittedQuizResponse,
    String? submittedQuizErrorMessage,

  }) {
    return QuizState(

      // GET QUESTIONS
      status: status ?? this.status,

      quizResponse:
          quizResponse ?? this.quizResponse,

      errorMessage:
          errorMessage ?? this.errorMessage,

      // SUBMIT QUIZ
      submitStatus:
          submitStatus ?? this.submitStatus,

      submitQuizResponse:
          submitQuizResponse ?? this.submitQuizResponse,

      submitErrorMessage:
          submitErrorMessage ?? this.submitErrorMessage,

      // GET SUBMITTED QUIZ
      submittedQuizStatus:
          submittedQuizStatus ?? this.submittedQuizStatus,

      submittedQuizResponse:
          submittedQuizResponse ?? this.submittedQuizResponse,

      submittedQuizErrorMessage:
          submittedQuizErrorMessage ??
              this.submittedQuizErrorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        quizResponse,
        errorMessage,

        submitStatus,
        submitQuizResponse,
        submitErrorMessage,

        submittedQuizStatus,
        submittedQuizResponse,
        submittedQuizErrorMessage,
      ];
}