import '../domain/enums/voice_language.dart';

class VoiceFormConfig {
  final VoiceLanguage defaultLanguage;

  // AI configuration
  final bool enableAiFallback;
  final int maxAiAttemptsPerQuestion;
  final Duration aiTimeout;

  // Speech configuration
  final Duration initialSpeechTimeout;
  final Duration shortAnswerSilence;
  final Duration longAnswerSilence;

  // Retry configuration
  final int maxLocalRetries;

  // Voice assistant controls
  final bool allowPause;
  final bool allowRepeat;
  final bool allowOptionalSkip;
  final bool allowManualFallback;
  final bool allowPreviousQuestion;

  // Answer configuration
  final bool requireLongAnswerConfirmation;
  final bool confirmAmbiguousAnswers;

  // Submission configuration
  final bool autoAdvance;
  final bool autoSubmit;
  final bool requireSubmitConfirmation;

  const VoiceFormConfig({
    this.defaultLanguage = VoiceLanguage.english,

    // AI
    this.enableAiFallback = false,
    this.maxAiAttemptsPerQuestion = 1,
    this.aiTimeout = const Duration(seconds: 10),

    // Speech
    this.initialSpeechTimeout =
        const Duration(seconds: 15),

    this.shortAnswerSilence =
        const Duration(seconds: 3),

    this.longAnswerSilence =
        const Duration(seconds: 5),

    // Retry
    this.maxLocalRetries = 2,

    // Controls
    this.allowPause = true,
    this.allowRepeat = true,
    this.allowOptionalSkip = true,
    this.allowManualFallback = true,
    this.allowPreviousQuestion = true,

    // Answers
    this.requireLongAnswerConfirmation = true,
    this.confirmAmbiguousAnswers = true,

    // Submission
    this.autoAdvance = true,
    this.autoSubmit = false,
    this.requireSubmitConfirmation = true,
  });
}