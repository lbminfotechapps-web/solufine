import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:solufine/core/config/remark_ai_config.dart';

import '../../domain/repositories/remark_ai_repository.dart';

import '../models/remark_ai_request_model.dart';
import '../models/remark_ai_response_model.dart';

abstract class RemarkAiRemoteDataSource {
  Future<RemarkAiResponseModel> generateRemark(
    RemarkAiRequestModel request,
  );
}

class RemarkAiRemoteDataSourceImpl
    implements RemarkAiRemoteDataSource {

  final Dio dio;

  RemarkAiRemoteDataSourceImpl({
    required this.dio,
  });

  // ==========================================================
  // GENERATE AI REMARK
  // ==========================================================

  @override
  Future<RemarkAiResponseModel> generateRemark(
    RemarkAiRequestModel request,
  ) async {

    try {

      // ======================================================
      // 1. FETCH API KEY AND MODEL FROM EXISTING API
      // ======================================================

      final RemarkAiCredentials credentials;

      try {
        credentials = await RemarkAiConfig.getOpenAiKey();

      } on DioException catch (e) {

        debugPrint(
          'AI KEY API ERROR STATUS: ${e.response?.statusCode}',
        );

        throw const RemarkAiException(
          'Unable to fetch AI configuration from server.',
        );
      }

      // ======================================================
      // 2. VALIDATE CREDENTIALS
      // ======================================================

      RemarkAiConfig.validate(credentials);

      if (kDebugMode) {

        debugPrint('====================================');
        debugPrint('          REMARK AI REQUEST');
        debugPrint('====================================');

        debugPrint(
          'AI MODEL: ${credentials.model}',
        );

        debugPrint(
          'AI ACTION: ${request.action.name}',
        );

        debugPrint(
          'TARGET LANGUAGE: ${request.targetLanguage}',
        );

        debugPrint(
          'API URL: ${RemarkAiConfig.baseUrl}',
        );

        debugPrint(
          'MAX OUTPUT TOKENS: ${RemarkAiConfig.maxOutputTokens}',
        );

        debugPrint('API KEY AVAILABLE: YES');

        debugPrint('====================================');
      }

      // ======================================================
      // 3. CREATE REQUEST BODY
      // ======================================================

      final Map<String, dynamic> requestBody =
          request.toJson(
        model: credentials.model,
      );

      // ======================================================
      // 4. CALL OPENAI RESPONSES API
      // ======================================================

      final response = await dio.post<dynamic>(

        RemarkAiConfig.baseUrl,

        data: requestBody,

        options: Options(

          headers: {

            'Authorization':
                'Bearer ${credentials.apiKey}',

            'Content-Type': 'application/json',

            'Accept': 'application/json',
          },

          sendTimeout:
              const Duration(seconds: 30),

          receiveTimeout:
              const Duration(seconds: 60),

          followRedirects: false,
        ),
      );

      // ======================================================
      // 5. RESPONSE STATUS
      // ======================================================

      if (kDebugMode) {

        debugPrint('====================================');
        debugPrint('          REMARK AI RESPONSE');
        debugPrint('====================================');

        debugPrint(
          'AI STATUS CODE: ${response.statusCode}',
        );
      }

      // ======================================================
      // 6. DECODE RESPONSE
      // ======================================================

      final dynamic data = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;

      if (data is! Map) {

        throw const RemarkAiException(
          'Invalid response from OpenAI.',
        );
      }

      // ======================================================
      // 7. CHECK RESPONSE COMPLETION STATUS
      // ======================================================

      final String responseStatus =
          data['status']?.toString() ?? '';

      if (kDebugMode) {

        debugPrint(
          'AI RESPONSE STATUS: $responseStatus',
        );
      }

      if (responseStatus == 'incomplete') {

        final incompleteDetails =
            data['incomplete_details'];

        final reason = incompleteDetails is Map
            ? incompleteDetails['reason']?.toString()
            : null;

        if (reason == 'max_output_tokens') {

          throw const RemarkAiException(
            'AI token limit reached. Please regenerate.',
          );
        }

        throw const RemarkAiException(
          'AI response is incomplete. Please try again.',
        );
      }

      if (responseStatus != 'completed') {

        throw const RemarkAiException(
          'AI could not complete the remark. Please retry.',
        );
      }

      // ======================================================
      // 8. EXTRACT GENERATED TEXT
      // ======================================================

      final String generatedText =
          _extractGeneratedText(data);

      if (generatedText.trim().isEmpty) {

        throw const RemarkAiException(
          'AI returned an empty remark.',
        );
      }

      // ======================================================
      // 9. TOKEN USAGE
      // ======================================================

      if (kDebugMode) {

        final usage = data['usage'];

        if (usage is Map) {

          debugPrint(
            'INPUT TOKENS: ${usage['input_tokens']}',
          );

          debugPrint(
            'OUTPUT TOKENS: ${usage['output_tokens']}',
          );

          debugPrint(
            'TOTAL TOKENS: ${usage['total_tokens']}',
          );
        }

        debugPrint('AI REMARK GENERATED SUCCESSFULLY');

        debugPrint('====================================');
      }

      // ======================================================
      // 10. RETURN RESPONSE MODEL
      // ======================================================

      return RemarkAiResponseModel(
        text: generatedText.trim(),
      );

    } on RemarkAiException {

      rethrow;

    } on StateError catch (e) {

      throw RemarkAiException(
        e.message.toString(),
      );

    } on DioException catch (e) {

      // ======================================================
      // HANDLE DIO ERROR
      // ======================================================

      final int? statusCode =
          e.response?.statusCode;

      final dynamic errorData =
          e.response?.data;

      String? errorCode;

      if (errorData is Map) {

        final error = errorData['error'];

        if (error is Map) {

          errorCode =
              error['code']?.toString();
        }
      }

      if (kDebugMode) {

        debugPrint('====================================');
        debugPrint('          REMARK AI ERROR');
        debugPrint('====================================');

        debugPrint(
          'ERROR STATUS CODE: $statusCode',
        );

        debugPrint(
          'ERROR TYPE: ${e.type}',
        );

        debugPrint(
          'OPENAI ERROR CODE: $errorCode',
        );

        debugPrint('====================================');
      }

      // ======================================================
      // 400 - INVALID REQUEST
      // ======================================================

      if (statusCode == 400) {

        throw const RemarkAiException(
          'Invalid OpenAI request. Check model configuration.',
        );
      }

      // ======================================================
      // 401 - INVALID API KEY
      // ======================================================

      if (statusCode == 401) {

        throw const RemarkAiException(
          'Invalid or expired OpenAI API key.',
        );
      }

      // ======================================================
      // 403 - PERMISSION DENIED
      // ======================================================

      if (statusCode == 403) {

        throw const RemarkAiException(
          'OpenAI API permission denied.',
        );
      }

      // ======================================================
      // 404 - MODEL NOT FOUND
      // ======================================================

      if (statusCode == 404) {

        throw const RemarkAiException(
          'OpenAI model or API endpoint not found.',
        );
      }

      // ======================================================
      // 429 - QUOTA / RATE LIMIT
      // ======================================================

      if (statusCode == 429) {

        if (errorCode == 'insufficient_quota') {

          throw const RemarkAiException(
            'OpenAI quota exceeded. Please check billing.',
          );
        }

        throw const RemarkAiException(
          'Too many AI requests. Please try again later.',
        );
      }

      // ======================================================
      // SERVER ERROR
      // ======================================================

      if (statusCode != null && statusCode >= 500) {

        throw const RemarkAiException(
          'OpenAI server is temporarily unavailable.',
        );
      }

      // ======================================================
      // CONNECTION TIMEOUT
      // ======================================================

      if (
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout
      ) {

        throw const RemarkAiException(
          'AI request timed out. Please try again.',
        );
      }

      // ======================================================
      // INTERNET CONNECTION ERROR
      // ======================================================

      if (e.type == DioExceptionType.connectionError) {

        throw const RemarkAiException(
          'Please check your internet connection.',
        );
      }

      // ======================================================
      // REQUEST CANCELLED
      // ======================================================

      if (e.type == DioExceptionType.cancel) {

        throw const RemarkAiException(
          'AI request was cancelled.',
        );
      }

      throw const RemarkAiException(
        'Unable to generate AI remark.',
      );

    } on FormatException {

      throw const RemarkAiException(
        'Invalid OpenAI response format.',
      );

    } catch (e) {

      if (kDebugMode) {

        debugPrint(
          'Unexpected remark AI error: ${e.runtimeType}',
        );
      }

      throw const RemarkAiException(
        'Something went wrong while generating remark.',
      );
    }
  }

  // ==========================================================
  // EXTRACT TEXT FROM OPENAI RESPONSES API
  // ==========================================================

  String _extractGeneratedText(Map data) {

    final dynamic output = data['output'];

    if (output is! List) {

      throw const RemarkAiException(
        'OpenAI response does not contain output.',
      );
    }

    final List<String> textParts = [];

    for (final item in output) {

      if (item is! Map) continue;

      // Ignore reasoning and other output items.
      if (item['type'] != 'message') continue;

      final dynamic content = item['content'];

      if (content is! List) continue;

      for (final part in content) {

        if (part is! Map) continue;

        // ==================================================
        // AI REFUSAL
        // ==================================================

        if (part['type'] == 'refusal') {

          throw const RemarkAiException(
            'AI could not process this remark.',
          );
        }

        // ==================================================
        // AI GENERATED TEXT
        // ==================================================

        if (part['type'] == 'output_text') {

          final dynamic text = part['text'];

          if (text is String &&
              text.trim().isNotEmpty) {

            textParts.add(text);
          }
        }
      }
    }

    return textParts.join('\n').trim();
  }
}