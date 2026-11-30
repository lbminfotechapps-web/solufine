import 'package:equatable/equatable.dart';

abstract class QuizEvent extends Equatable {
  const QuizEvent();

  @override
  List<Object?> get props => [];
}

// GET QUIZ QUESTIONS
class GetQuizQuestionsEvent extends QuizEvent {
  final String articleId;

  const GetQuizQuestionsEvent({
    required this.articleId,
  });

  @override
  List<Object?> get props => [articleId];
}

// SUBMIT QUIZ
class SubmitQuizEvent extends QuizEvent {
  final int loginUserId;
  final int articleId;
  final String quizName;
  final List<Map<String, int>> quizArr;

  SubmitQuizEvent({
    required this.loginUserId,
    required this.articleId,
    required this.quizName,
    required List<Map<String, int>> quizArr,
  }) : quizArr = List.unmodifiable(
         quizArr.map(
           (answer) => Map<String, int>.unmodifiable(answer),
         ),
       );

  @override
  List<Object?> get props => [
    loginUserId,
    articleId,
    quizName,
    quizArr,
  ];
}

class GetSubmittedQuizEvent extends QuizEvent {
  final int loginUserId;
  final String articleId;

  const GetSubmittedQuizEvent({
    required this.loginUserId,
    required this.articleId,
  });

  @override
  List<Object?> get props => [
        loginUserId,
        articleId,
      ];
} 