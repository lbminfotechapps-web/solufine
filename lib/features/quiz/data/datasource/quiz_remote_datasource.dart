import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:solufine/core/api_constant/api_client.dart';
import '../model/quiz_response_model.dart';
import '../model/submit_quiz_model.dart';
import '../model/submitted_quiz_model.dart';

class QuizRemoteDataSource {
  final Dio dio;

  QuizRemoteDataSource(this.dio);

  Future<QuizResponseModel> getQuizQuestions(
    String articleId,
  ) async {
    final url =
        '${ApiClient.baseUrl}${ApiClient.getQuizQuestions}';

    debugPrint('QUIZ API URL: $url');
    debugPrint('QUIZ ARTICLE ID: $articleId');

    final response = await dio.post(
      url,
      data: {
        'article_id': articleId,
      },
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
      ),
    );

    

    debugPrint('QUIZ STATUS CODE: ${response.statusCode}');
    debugPrint('QUIZ RESPONSE: ${response.data}');

    final data = response.data is String
        ? jsonDecode(response.data)
        : response.data;

    return QuizResponseModel.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  Future<SubmitQuizModel> submitQuiz({
  required int loginUserId,
  required int articleId,
  required String quizName,
  required List<Map<String, int>> quizArr,
}) async {
  final url =
      '${ApiClient.baseUrl}${ApiClient.submitQuiz}';

  final Map<String, dynamic> requestData = {
    'login_user_id': loginUserId,
    'article_id': articleId,
    'quiz_name': quizName,
    'quiz_arr': quizArr,
  };

  debugPrint('SUBMIT QUIZ URL: $url');
  debugPrint('SUBMIT QUIZ REQUEST: ${jsonEncode(requestData)}');

  final response = await dio.post(
    url,
    data: requestData,
    options: Options(
      contentType: Headers.jsonContentType,
    ),
  );

  debugPrint('SUBMIT QUIZ STATUS: ${response.statusCode}');
  debugPrint('SUBMIT QUIZ RESPONSE: ${response.data}');

  final data = response.data is String
      ? jsonDecode(response.data)
      : response.data;

  return SubmitQuizModel.fromJson(
    Map<String, dynamic>.from(data as Map),
  );
}

Future<SubmittedQuizResponseModel> getSubmittedQuiz({
  required int loginUserId,
  required String articleId,
}) async {
  final url =
      '${ApiClient.baseUrl}${ApiClient.getSubmittedQuiz}';

  final requestData = {
    'login_user_id': loginUserId,
    'article_id': articleId,
  };

  debugPrint('GET SUBMITTED QUIZ URL: $url');
  debugPrint('GET SUBMITTED QUIZ PARAMS: $requestData');

  final response = await dio.post(
    url,
    data: requestData,
    options: Options(
      contentType: Headers.formUrlEncodedContentType,
    ),
  );

  debugPrint(
    'GET SUBMITTED QUIZ STATUS: ${response.statusCode}',
  );

  debugPrint(
    'GET SUBMITTED QUIZ RESPONSE: ${response.data}',
  );

  final data = response.data is String
      ? jsonDecode(response.data)
      : response.data;

  return SubmittedQuizResponseModel.fromJson(
    Map<String, dynamic>.from(data as Map),
  );
}
}