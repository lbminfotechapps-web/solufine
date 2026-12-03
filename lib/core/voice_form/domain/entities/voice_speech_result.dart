enum VoiceSpeechStatus {
  idle,
  initializing,
  ready,
  listening,
  speechDetected,
  speechEnded,
  stopped,
  noSpeech,
  unavailable,
  error,
}

class VoiceSpeechResult {
  final String text;

  // Unique recognition session identifier
  final String sessionId;

  // Whether the speech result is finalized
  final bool isFinal;

  // Recognition confidence, when available
  final double? confidence;

  final String? locale;

  final DateTime? timestamp;

  const VoiceSpeechResult({
    required this.text,
    required this.sessionId,
    this.isFinal = false,
    this.confidence,
    this.locale,
    this.timestamp,
  });

  bool get hasText => text.trim().isNotEmpty;

  bool get isPartial => !isFinal;
}

class VoiceSpeechEvent {
  final VoiceSpeechStatus status;

  final String? sessionId;

  final String? message;

  final String? errorCode;

  const VoiceSpeechEvent({
    required this.status,
    this.sessionId,
    this.message,
    this.errorCode,
  });
}