import '../entities/submit_quiz_entity.dart';
import '../repository/quiz_repository.dart';

class SubmitQuizUseCase {
  final QuizRepository repository;

  SubmitQuizUseCase(this.repository);

  Future<SubmitQuizEntity> call({
    required int loginUserId,
    required int articleId,
    required String quizName,
    required List<Map<String, int>> quizArr,
  }) {
    return repository.submitQuiz(
      loginUserId: loginUserId,
      articleId: articleId,
      quizName: quizName,
      quizArr: quizArr,
    );
  }
}