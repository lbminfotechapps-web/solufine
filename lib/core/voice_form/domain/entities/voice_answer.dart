import 'package:solufine/core/voice_form/domain/enums/voice_session_status.dart';

import '../enums/voice_answer_status.dart';
import 'voice_option.dart';

class VoiceAnswer {
  final String questionId;

  // Original recognized speech
  final String rawText;

  // Processed or normalized answer
  final String normalizedText;

  // Actual value used by the form
  final Object? value;

  // Selected dropdown or API options
  final List<VoiceOption> selectedOptions;

  // Possible matches when clarification is required
  final List<VoiceOption> candidateOptions;

  final VoiceAnswerStatus status;

  final VoiceAnswerSource source;

  final String? message;

  final double? confidence;

  final DateTime? answeredAt;

  const VoiceAnswer({
    required this.questionId,
    this.rawText = '',
    this.normalizedText = '',
    this.value,
    this.selectedOptions = const [],
    this.candidateOptions = const [],
    this.status = VoiceAnswerStatus.pending,
    this.source = VoiceAnswerSource.none,
    this.message,
    this.confidence,
    this.answeredAt,
  });

  bool get isValid =>
      status == VoiceAnswerStatus.valid;

  bool get isSkipped =>
      status == VoiceAnswerStatus.skipped;

  bool get isCompleted =>
      isValid || isSkipped;

  bool get isResolvedByAi =>
      source == VoiceAnswerSource.ai;

  bool get requiresClarification =>
      status == VoiceAnswerStatus.ambiguous;

  String? get selectedOptionId =>
      selectedOptions.length == 1
          ? selectedOptions.first.id
          : null;

  List<String> get selectedOptionIds =>
      selectedOptions.map((option) => option.id).toList();

  String get displayValue {
    if (selectedOptions.isNotEmpty) {
      return selectedOptions
          .map((option) => option.label)
          .join(', ');
    }

    if (normalizedText.isNotEmpty) {
      return normalizedText;
    }

    return rawText;
  }
}