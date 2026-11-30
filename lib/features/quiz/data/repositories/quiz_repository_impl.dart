import 'package:solufine/features/quiz/domain/entities/submitted_quiz_entity.dart';

import '../../domain/entities/quiz_response_entity.dart';
import '../../domain/entities/submit_quiz_entity.dart';

import '../../domain/repository/quiz_repository.dart';
import '../datasource/quiz_remote_datasource.dart';

class QuizRepositoryImpl implements QuizRepository {
  final QuizRemoteDataSource remoteDataSource;

  QuizRepositoryImpl(this.remoteDataSource);

  // GET QUIZ QUESTIONS
  @override
  Future<QuizResponseEntity> getQuizQuestions(
    String articleId,
  ) {
    return remoteDataSource.getQuizQuestions(articleId);
  }

  // SUBMIT QUIZ
  @override
  Future<SubmitQuizEntity> submitQuiz({
    required int loginUserId,
    required int articleId,
    required String quizName,
    required List<Map<String, int>> quizArr,
  }) {
    return remoteDataSource.submitQuiz(
      loginUserId: loginUserId,
      articleId: articleId,
      quizName: quizName,
      quizArr: quizArr,
    );
  }

@override
Future<SubmittedQuizResponseEntity> getSubmittedQuiz({
  required int loginUserId,
  required String articleId,
}) {
  return remoteDataSource.getSubmittedQuiz(
    loginUserId: loginUserId,
    articleId: articleId,
  );
}
}