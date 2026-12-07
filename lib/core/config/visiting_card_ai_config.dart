import 'package:flutter/foundation.dart';

class VisitingCardAiConfig {
  VisitingCardAiConfig._();

  static const String baseUrl = 'https://api.openai.com/v1/';

  static const bool enableTokenLimit = true;
  // Maximum input + output tokens per scan.
  static const int maxTotalTokens = 8000;
  // Minimum tokens reserved for JSON response.
  static const int minimumOutputTokens = 300;

  static const bool enableLocalOcr = false;
  static const bool autoDetectLanguage = true;
  static const bool enableDoubleVerification = false;
  static const int maxImageSize = 10 * 1024 * 1024;

  

  static void validate() {
    if (!kDebugMode) {
      throw Exception('Direct AI scanning is for debug testing only.');
    }
  }
}
