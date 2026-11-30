import '../entities/submitted_quiz_entity.dart';
import '../repository/quiz_repository.dart';

class GetSubmittedQuizUseCase {
  final QuizRepository repository;

  GetSubmittedQuizUseCase(this.repository);

  Future<SubmittedQuizResponseEntity> call({
    required int loginUserId,
    required String articleId,
  }) {
    return repository.getSubmittedQuiz(
      loginUserId: loginUserId,
      articleId: articleId,
    );
  }
}