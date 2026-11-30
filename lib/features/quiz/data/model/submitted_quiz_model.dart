import '../../domain/entities/submitted_quiz_entity.dart';

// COMPLETE API RESPONSE MODEL
class SubmittedQuizResponseModel
    extends SubmittedQuizResponseEntity {
  const SubmittedQuizResponseModel({
    required super.status,
    required super.message,
    required super.result,
  });

  factory SubmittedQuizResponseModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return SubmittedQuizResponseModel(
      status: json['status'] == true,

      message: json['message']?.toString() ?? '',

      result: (json['result'] as List? ?? [])
          .map(
            (e) => SubmittedQuizModel.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );
  }
}

// INDIVIDUAL QUIZ MODEL
class SubmittedQuizModel extends SubmittedQuizEntity {
  const SubmittedQuizModel({
    required super.conductQuizId,
    required super.articleId,
    required super.id,
    required super.quizName,
    required super.startDate,
    required super.endDate,
    required super.createdBy,
    required super.createdDate,
    required super.updatedBy,
    required super.updatedDate,
    required super.systemDate,
    required super.isDeleted,
    required super.answers,
    required super.totalQuestions,
    required super.correctAnswers,
    required super.wrongAnswers,
    required super.score,
  });

  factory SubmittedQuizModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return SubmittedQuizModel(
      conductQuizId:
          json['fld_conduct_quiz_id']?.toString() ?? '',

      articleId:
          json['fld_article_id']?.toString() ?? '',

      id:
          json['fld_id']?.toString() ?? '',

      quizName:
          json['fld_quiz_name']?.toString() ?? '',

      startDate:
          json['fld_start_date']?.toString() ?? '',

      endDate:
          json['fld_end_date']?.toString() ?? '',

      createdBy:
          json['fld_created_by']?.toString() ?? '',

      createdDate:
          json['fld_created_date']?.toString() ?? '',

      updatedBy:
          json['fld_updated_by']?.toString() ?? '',

      updatedDate:
          json['fld_updated_date']?.toString() ?? '',

      systemDate:
          json['fld_system_date']?.toString() ?? '',

      isDeleted:
          json['fld_isdeleted']?.toString() ?? '',

      answers: (json['answers'] as List? ?? [])
          .map(
            (e) => SubmittedQuizAnswerModel.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),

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

      score: double.tryParse(
            json['score']?.toString() ?? '',
          ) ??
          0.0,
    );
  }
}

// INDIVIDUAL ANSWER MODEL
class SubmittedQuizAnswerModel
    extends SubmittedQuizAnswerEntity {
  const SubmittedQuizAnswerModel({
    required super.conductQuizDetailId,
    required super.questionId,
    required super.questionName,
    required super.answerId,
    required super.answer,
    required super.isCorrect,
  });

  factory SubmittedQuizAnswerModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return SubmittedQuizAnswerModel(
      conductQuizDetailId:
          json['fld_conduct_quiz_detail_id']
              ?.toString() ?? '',

      questionId:
          json['fld_quiz_question_id']
              ?.toString() ?? '',

      questionName:
          json['fld_question_name']
              ?.toString() ?? '',

      answerId:
          json['fld_quiz_answer_id']
              ?.toString() ?? '',

      answer:
          json['fld_answer']?.toString() ?? '',

      isCorrect:
          json['fld_is_correct']?.toString() == '1',
    );
  }
}