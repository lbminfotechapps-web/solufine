import 'dart:async';

import '../../config/voice_form_config.dart';

import 'voice_answer.dart';
import 'voice_question.dart';

typedef VoiceFormValidator = FutureOr<String?> Function(
  Map<String, VoiceAnswer> answers,
);

typedef VoiceFormCallback = FutureOr<void> Function(
  Map<String, VoiceAnswer> answers,
);

class VoiceFormDefinition {
  // Unique form identifier
  final String id;

  final String title;

  final String welcomeMessage;

  final String completionMessage;

  // All questions for the current form
  final List<VoiceQuestion> questions;

  // Voice engine settings
  final VoiceFormConfig config;

  // Existing form answers, if any
  final Map<String, VoiceAnswer> initialAnswers;

  // Complete form validation
  final VoiceFormValidator? validator;

  // Called when voice questions are completed
  final VoiceFormCallback? onCompleted;

  // Existing form submission callback
  final VoiceFormCallback? onSubmit;

  // Called when voice session is cancelled
  final VoiceFormCallback? onCancelled;

  const VoiceFormDefinition({
    required this.id,
    required this.title,
    required this.questions,
    this.welcomeMessage =
        'Welcome. Let us fill your form using voice.',
    this.completionMessage =
        'Your form is completed. Please review your answers.',
    this.config = const VoiceFormConfig(),
    this.initialAnswers = const {},
    this.validator,
    this.onCompleted,
    this.onSubmit,
    this.onCancelled,
  });

  int get totalQuestions => questions.length;

  List<VoiceQuestion> getActiveQuestions(
    Map<String, VoiceAnswer> answers,
  ) {
    return questions
        .where(
          (question) => question.isVisible(answers),
        )
        .toList();
  }

  List<VoiceQuestion> getMissingRequiredQuestions(
    Map<String, VoiceAnswer> answers,
  ) {
    return getActiveQuestions(answers)
        .where(
          (question) =>
              question.isRequired &&
              !(answers[question.id]?.isValid ?? false),
        )
        .toList();
  }

  bool areRequiredQuestionsCompleted(
    Map<String, VoiceAnswer> answers,
  ) {
    return getMissingRequiredQuestions(answers).isEmpty;
  }
}