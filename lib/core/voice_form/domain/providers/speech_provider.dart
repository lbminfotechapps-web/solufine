import '../entities/voice_speech_result.dart';
import '../enums/voice_language.dart';

abstract class SpeechProvider {
  /// Unique provider name.
  String get providerId;

  /// Whether provider supports continuous recognition.
  bool get supportsContinuousListening;

  /// Whether recognition is currently active.
  bool get isListening;

  /// Initialize provider and check availability.
  Future<bool> initialize();

  /// Get supported speech recognition locales.
  Future<List<String>> getSupportedLocales();

  /// Stream of partial and final recognition results.
  Stream<VoiceSpeechResult> get results;

  /// Stream of speech recognition lifecycle events.
  Stream<VoiceSpeechEvent> get events;

  /// Optional microphone sound level updates.
  Stream<double> get soundLevels;

  /// Start listening to the user.
  Future<void> startListening({
    required String sessionId,
    required VoiceLanguage language,
    required Duration listenFor,
    required Duration pauseFor,
    bool partialResults = true,
  });

  /// Stop listening and preserve recognized results.
  Future<void> stopListening();

  /// Cancel current recognition.
  Future<void> cancel();

  /// Release provider resources.
  Future<void> dispose();
}