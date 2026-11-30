import 'package:equatable/equatable.dart';

class SubmitQuizEntity extends Equatable {
  final bool status;
  final String message;
  final SubmitQuizResultEntity? result;

  const SubmitQuizEntity({
    required this.status,
    required this.message,
    this.result,
  });

  @override
  List<Object?> get props => [
    status,
    message,
    result,
  ];
}

class SubmitQuizResultEntity extends Equatable {
  final int conductQuizId;
  final int totalQuestions;
  final int correctAnswers;
  final int wrongAnswers;
  final int score;

  const SubmitQuizResultEntity({
    required this.conductQuizId,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.score,
  });

  @override
  List<Object?> get props => [
    conductQuizId,
    totalQuestions,
    correctAnswers,
    wrongAnswers,
    score,
  ];
}