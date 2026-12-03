import '../entities/voice_profile.dart';
import '../enums/voice_language.dart';

enum VoiceTtsStatus {
  idle,
  initializing,
  ready,
  speaking,
  completed,
  stopped,
  error,
}

abstract class TtsProvider {
  /// Unique provider name.
  String get providerId;

  /// Whether the assistant is currently speaking.
  bool get isSpeaking;

  /// Initialize voice provider.
  Future<bool> initialize();

  /// Get available assistant voices.
  Future<List<VoiceProfile>> getAvailableVoices();

  /// Select assistant voice.
  Future<void> setVoice(VoiceProfile profile);

  /// Change speaking language.
  Future<void> setLanguage(VoiceLanguage language);

  /// Listen to TTS lifecycle changes.
  Stream<VoiceTtsStatus> get statusStream;

  /// Speak a question or message.
  ///
  /// Completes when audio playback finishes.
  /// Throws an exception if playback fails or is cancelled.
  Future<void> speak(String text);

  /// Stop current voice playback.
  Future<void> stop();

  /// Release provider resources.
  Future<void> dispose();
}