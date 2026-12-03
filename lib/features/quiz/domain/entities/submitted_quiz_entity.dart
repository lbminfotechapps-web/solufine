import 'package:equatable/equatable.dart';

// COMPLETE API RESPONSE
class SubmittedQuizResponseEntity extends Equatable {
  final bool status;
  final String message;
  final List<SubmittedQuizEntity> result;

  const SubmittedQuizResponseEntity({
    required this.status,
    required this.message,
    required this.result,
  });

  @override
  List<Object?> get props => [status, message, result];
}

// INDIVIDUAL SUBMITTED QUIZ
class SubmittedQuizEntity extends Equatable {
  final String conductQuizId;
  final String articleId;
  final String id;
  final String quizName;
  final String startDate;
  final String endDate;
  final String createdBy;
  final String createdDate;
  final String updatedBy;
  final String updatedDate;
  final String systemDate;
  final String isDeleted;

  final List<SubmittedQuizAnswerEntity> answers;

  final int totalQuestions;
  final int correctAnswers;
  final int wrongAnswers;
  final double score;

  const SubmittedQuizEntity({
    required this.conductQuizId,
    required this.articleId,
    required this.id,
    required this.quizName,
    required this.startDate,
    required this.endDate,
    required this.createdBy,
    required this.createdDate,
    required this.updatedBy,
    required this.updatedDate,
    required this.systemDate,
    required this.isDeleted,
    required this.answers,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.score,
  });

  @override
  List<Object?> get props => [
    conductQuizId,
    articleId,
    id,
    quizName,
    startDate,
    endDate,
    createdBy,
    createdDate,
    updatedBy,
    updatedDate,
    systemDate,
    isDeleted,
    answers,
    totalQuestions,
    correctAnswers,
    wrongAnswers,
    score,
  ];
}

// INDIVIDUAL QUESTION AND SELECTED ANSWER
class SubmittedQuizAnswerEntity extends Equatable {
  final String conductQuizDetailId;
  final String questionId;
  final String questionName;
  final String answerId;
  final String answer;
  final String correctAnswId;
  final String correctAnswer;
  final bool isCorrect;

  const SubmittedQuizAnswerEntity({
    required this.conductQuizDetailId,
    required this.questionId,
    required this.questionName,
    required this.answerId,
    required this.answer,
    required this.correctAnswId,
    required this.correctAnswer,
    required this.isCorrect,
  });

  @override
  List<Object?> get props => [
    conductQuizDetailId,
    questionId,
    questionName,
    answerId,
    answer,
    isCorrect,
    correctAnswId,
    correctAnswer,
  ];
}
