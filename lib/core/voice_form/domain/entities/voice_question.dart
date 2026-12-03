import 'dart:async';

import '../enums/voice_field_type.dart';
import '../enums/voice_language.dart';

import 'voice_answer.dart';
import 'voice_option.dart';

typedef VoiceAnswerValidator = FutureOr<String?> Function(
  VoiceAnswer answer,
);

typedef VoiceAnswerCallback = FutureOr<void> Function(
  VoiceAnswer answer,
);

typedef VoiceOptionsLoader = Future<List<VoiceOption>> Function(
  String query,
);

typedef VoiceQuestionCondition = bool Function(
  Map<String, VoiceAnswer> answers,
);

typedef VoiceSkipCallback = FutureOr<void> Function();

class VoiceQuestion {
  // Unique question identifier
  final String id;

  // Field label displayed in UI
  final String label;

  // Default spoken question
  final String question;

  // Translated spoken questions
  final Map<VoiceLanguage, String> translations;

  // Expected answer type
  final VoiceFieldType fieldType;

  // Mandatory or optional
  final bool isRequired;

  // Allow AI processing for this field
  final bool allowAiFallback;

  // Long answer handling
  final bool isLongAnswer;

  // Require explicit "Done" command or button
  final bool requireDoneCommand;

  // Confirm answer before saving
  final bool requireConfirmation;

  // Static dropdown options
  final List<VoiceOption> options;

  // Dynamic API options
  final VoiceOptionsLoader? loadOptions;

  // Custom validation
  final VoiceAnswerValidator? validator;

  // Callback after successful validation
  final VoiceAnswerCallback onAnswer;

  // Callback when optional question is skipped
  final VoiceSkipCallback? onSkip;

  // Conditional question visibility
  final VoiceQuestionCondition? shouldAsk;

  // Fields that must be reconsidered when
  // this question's answer changes
  final List<String> dependentQuestionIds;

  // Optional field-specific retry limit
  final int? maxRetries;

  // Optional field-specific silence duration
  final Duration? silenceTimeout;

  // Helper text
  final String? hint;

  const VoiceQuestion({
    required this.id,
    required this.label,
    required this.question,
    required this.fieldType,
    required this.onAnswer,
    this.translations = const {},
    this.isRequired = true,
    this.allowAiFallback = true,
    this.isLongAnswer = false,
    this.requireDoneCommand = false,
    this.requireConfirmation = false,
    this.options = const [],
    this.loadOptions,
    this.validator,
    this.onSkip,
    this.shouldAsk,
    this.dependentQuestionIds = const [],
    this.maxRetries,
    this.silenceTimeout,
    this.hint,
  });

  String getQuestion(VoiceLanguage language) {
    return translations[language] ?? question;
  }

  bool get canSkip => !isRequired;

  bool get hasStaticOptions => options.isNotEmpty;

  bool get hasDynamicOptions => loadOptions != null;

  bool isVisible(
    Map<String, VoiceAnswer> answers,
  ) {
    return shouldAsk?.call(answers) ?? true;
  }
}