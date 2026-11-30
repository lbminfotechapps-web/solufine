import '../../domain/entities/submit_quiz_entity.dart';

class SubmitQuizModel extends SubmitQuizEntity {
  const SubmitQuizModel({
    required super.status,
    required super.message,
    super.result,
  });

  factory SubmitQuizModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return SubmitQuizModel(
      status: json['status'] == true,

      message: json['message']?.toString() ?? '',

      result: json['result'] is Map
          ? SubmitQuizResultModel.fromJson(
              Map<String, dynamic>.from(json['result']),
            )
          : null,
    );
  }
}

class SubmitQuizResultModel extends SubmitQuizResultEntity {
  const SubmitQuizResultModel({
    required super.conductQuizId,
    required super.totalQuestions,
    required super.correctAnswers,
    required super.wrongAnswers,
    required super.score,
  });

  factory SubmitQuizResultModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return SubmitQuizResultModel(
      conductQuizId: int.tryParse(
            json['conduct_quiz_id']?.toString() ?? '',
          ) ??
          0,

      totalQuestions: int.tryParse(
            json['total_questions']?.toString() ?? '',
          ) ??
          0,

      correctAnswers: int.tryParse(
            json['correct_answers']?.toString() ?? '',
          ) ??
          0,

      wrongAnswers: int.tryParse(
            json['wrong_answers']?.toString() ?? '',
          ) ??
          0,

      score: int.tryParse(
            json['score']?.toString() ?? '',
          ) ??
          0,
    );
  }
}