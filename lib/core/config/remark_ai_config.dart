import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:solufine/core/api_constant/api_client.dart';
import 'package:solufine/core/api_constant/dio_client.dart';

// ==========================================================
// AI CREDENTIALS
// ==========================================================

class RemarkAiCredentials {
  final String apiKey;
  final String model;

  const RemarkAiCredentials({
    required this.apiKey,
    required this.model,
  });
}

// ==========================================================
// REMARK AI CONFIGURATION
// ==========================================================

class RemarkAiConfig {
  RemarkAiConfig._();

  // ==========================================================
  // OPENAI CONFIGURATION
  // ==========================================================

  static const String baseUrl ='https://api.openai.com/v1/responses';

  // ==========================================================
  // TOKEN CONFIGURATION
  // ==========================================================
  static const bool enableTokenLimit = true;
  static const int maxOutputTokens = 2000;
  static const int maxRemarkLength = 1000;
  static const bool autoDetectLanguage = true;

  // ==========================================================
  // GET OPENAI KEY AND MODEL
  // ==========================================================

  static Future<RemarkAiCredentials> getOpenAiKey() async {
    debugPrint('====================================');
    debugPrint('FETCHING REMARK AI CONFIGURATION');
    debugPrint('====================================');

    final response = await DioClient().client.get(
      ApiClient.openiAiKey,
    );
    debugPrint(
      'KEY API URL: ${response.requestOptions.uri}',
    );
    debugPrint(
      'KEY API STATUS: ${response.statusCode}',
    );

    // ========================================================
    // DECODE API RESPONSE
    // ========================================================

    final dynamic data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;

    if (data is! Map) {
      throw StateError(
        'Invalid OpenAI key API response.',
      );
    }

    // ========================================================
    // CHECK API STATUS
    // ========================================================

    if (data['status'] != true &&
        data['status'].toString() != '1') {

      throw StateError(
        'Unable to fetch OpenAI configuration.',
      );
    }

    // ========================================================
    // GET RESULT
    // ========================================================

    dynamic result = data['result'];

    // Support result as a list.
    if (result is List && result.isNotEmpty) {
      result = result.first;
    }

    if (result is! Map) {
      throw StateError(
        'Invalid OpenAI configuration data.',
      );
    }

    // ========================================================
    // EXTRACT KEY AND MODEL
    // ========================================================

    final String apiKey =
        result['api_key']?.toString().trim() ?? '';

    final String model =
        result['model']?.toString().trim() ?? '';

    final credentials = RemarkAiCredentials(
      apiKey: apiKey,
      model: model,
    );

    validate(credentials);
    return credentials;
  }

  // ==========================================================
  // VALIDATE CONFIGURATION
  // ==========================================================

  static void validate(
    RemarkAiCredentials credentials,
  ) 
  {

    if (credentials.apiKey.trim().isEmpty) {
      throw StateError(
        'OpenAI API key is not available.',
      );
    }
    if (credentials.model.trim().isEmpty) {
      throw StateError(
        'OpenAI model is not available.',
      );
    }
    debugPrint('====================================');
    debugPrint('REMARK AI CONFIGURATION');
    debugPrint(
      'BUILD MODE: ${kDebugMode ? "DEBUG" : kReleaseMode ? "RELEASE" : "PROFILE"}',
    );
    debugPrint(
      'MODEL: ${credentials.model}',
    );
    debugPrint(
      'TOKEN LIMIT: $enableTokenLimit',
    );
    debugPrint(
      'MAX OUTPUT TOKENS: $maxOutputTokens',
    );
    debugPrint(
      'MAX REMARK LENGTH: $maxRemarkLength',
    );
    debugPrint(
      'AUTO LANGUAGE: $autoDetectLanguage',
    );
    debugPrint('API KEY AVAILABLE: YES');
    debugPrint('CONFIGURATION VALIDATED');
    debugPrint('====================================');
  }
}