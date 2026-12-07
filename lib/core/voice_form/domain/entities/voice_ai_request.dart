import '../enums/voice_field_type.dart';
import '../enums/voice_language.dart';

import 'voice_option.dart';

class VoiceAiRequest {
  final String formId;

  final String questionId;

  final String question;

  final String rawAnswer;

  final VoiceFieldType fieldType;

  final VoiceLanguage language;

  final bool isRequired;

  final List<VoiceOption> allowedOptions;

  final int attemptNumber;

  final String? failureReason;

  const VoiceAiRequest({
    required this.formId,
    required this.questionId,
    required this.question,
    required this.rawAnswer,
    required this.fieldType,
    required this.language,
    this.isRequired = true,
    this.allowedOptions = const [],
    this.attemptNumber = 1,
    this.failureReason,
  });
}