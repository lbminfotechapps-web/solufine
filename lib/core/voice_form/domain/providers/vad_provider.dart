enum VoiceActivityStatus {
  idle,
  waitingForSpeech,
  speechStarted,
  speaking,
  silenceDetected,
  speechEnded,
  noSpeechTimeout,
  stopped,
  error,
}

class VoiceActivityEvent {
  final VoiceActivityStatus status;

  final String sessionId;

  final double? soundLevel;

  final Duration silenceDuration;

  final DateTime? timestamp;

  const VoiceActivityEvent({
    required this.status,
    required this.sessionId,
    this.soundLevel,
    this.silenceDuration = Duration.zero,
    this.timestamp,
  });
}

abstract class VadProvider {
  /// Unique activity detection provider name.
  String get providerId;

  /// Whether activity detection is active.
  bool get isActive;

  /// Initialize provider.
  Future<bool> initialize();

  /// Stream of activity detection events.
  Stream<VoiceActivityEvent> get events;

  /// Start activity monitoring.
  Future<void> start({
    required String sessionId,
    required Duration initialSpeechTimeout,
    required Duration silenceTimeout,
  });

  /// Receive microphone sound level from speech provider.
  void onSoundLevel(double level);

  /// Receive recognized speech updates.
  void onSpeechResult({
    required String text,
    required bool isFinal,
  });

  /// Stop activity monitoring.
  Future<void> stop();

  /// Reset timers and current activity state.
  void reset();

  /// Release provider resources.
  Future<void> dispose();
}