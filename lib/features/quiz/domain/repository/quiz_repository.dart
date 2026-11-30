import 'package:solufine/features/quiz/domain/entities/submitted_quiz_entity.dart';

import '../entities/quiz_response_entity.dart';
import '../entities/submit_quiz_entity.dart';

abstract class QuizRepository {

  // GET QUIZ QUESTIONS
  Future<QuizResponseEntity> getQuizQuestions(
    String articleId,
  );

  // SUBMIT QUIZ
  Future<SubmitQuizEntity> submitQuiz({
    required int loginUserId,
    required int articleId,
    required String quizName,
    required List<Map<String, int>> quizArr,
  });

  Future<SubmittedQuizResponseEntity> getSubmittedQuiz({
  required int loginUserId,
  required String articleId,
});
}