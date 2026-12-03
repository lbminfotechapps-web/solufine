import '../entities/voice_ai_request.dart';
import '../entities/voice_answer.dart';

abstract class AiProvider {
  /// Unique AI provider name.
  String get providerId;

  /// Whether the AI provider is enabled.
  bool get isEnabled;

  /// Initialize provider.
  Future<bool> initialize();

  /// Check whether provider is currently available.
  Future<bool> isAvailable();

  /// Understand an answer that local processing
  /// could not confidently resolve.
  Future<VoiceAnswer> resolveAnswer(
    VoiceAiRequest request,
  );

  /// Cancel an active AI request when supported.
  Future<void> cancel();

  /// Release provider resources.
  Future<void> dispose();
}