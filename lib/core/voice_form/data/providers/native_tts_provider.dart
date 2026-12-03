import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import '../../domain/entities/voice_profile.dart';
import '../../domain/enums/voice_language.dart';
import '../../domain/providers/tts_provider.dart';

class NativeTtsProvider implements TtsProvider {
  final FlutterTts _tts = FlutterTts();

  final StreamController<VoiceTtsStatus> _statusController =
      StreamController<VoiceTtsStatus>.broadcast();

  bool _initialized = false;
  bool _isSpeaking = false;
  bool _disposed = false;

  int _operationId = 0;

  Completer<void>? _activeSpeech;

  VoiceProfile? _selectedVoice;

  @override
  String get providerId => 'native_tts';

  @override
  bool get isSpeaking => _isSpeaking;

  VoiceProfile? get selectedVoice => _selectedVoice;

  @override
  Stream<VoiceTtsStatus> get statusStream => _statusController.stream;

  // ==========================================
  // INITIALIZE
  // ==========================================

  @override
  Future<bool> initialize() async {
    if (_disposed) return false;

    if (_initialized) return true;

    _emitStatus(VoiceTtsStatus.initializing);

    try {
      await _tts.awaitSpeakCompletion(true);

      await _tts.setSpeechRate(0.55);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);

      _tts.setStartHandler(() {
        if (_disposed || _activeSpeech == null) {
          return;
        }

        _isSpeaking = true;

        _emitStatus(VoiceTtsStatus.speaking);
      });

      _tts.setCompletionHandler(() {
        // Final completion is handled by speak().
        // Avoid advancing the question from here.
      });

      _tts.setCancelHandler(() {
        _isSpeaking = false;

        _emitStatus(VoiceTtsStatus.stopped);
      });

      _tts.setErrorHandler((message) {
        _isSpeaking = false;

        _emitStatus(VoiceTtsStatus.error);

        final active = _activeSpeech;

        if (active != null && !active.isCompleted) {
          active.completeError(StateError(message.toString()));
        }
      });

      _initialized = true;

      _emitStatus(VoiceTtsStatus.ready);

      return true;
    } catch (_) {
      _emitStatus(VoiceTtsStatus.error);

      return false;
    }
  }

  // ==========================================
  // LANGUAGE
  // ==========================================

  @override
  Future<void> setLanguage(VoiceLanguage language) async {
    if (!await initialize()) {
      throw StateError('TTS initialization failed.');
    }

    if (_isSpeaking) {
      throw StateError('Stop speaking before changing language.');
    }

    final requestedLocale = _normalizeLocale(language.locale);

    final requestedLanguage = requestedLocale.split('-').first;

    final allVoices = await getAvailableVoices();

    // Find voices belonging to the requested language.
    final matchingVoices = allVoices.where((voice) {
      final locale = _normalizeLocale(voice.locale);

      return locale.split('-').first == requestedLanguage;
    }).toList();

    // Prefer exact regional locale.
    matchingVoices.sort((a, b) {
      final aMatch = _normalizeLocale(a.locale) == requestedLocale ? 0 : 1;

      final bMatch = _normalizeLocale(b.locale) == requestedLocale ? 0 : 1;

      return aMatch.compareTo(bMatch);
    });

    print('========== TTS LANGUAGE ==========');
    print('Requested language: ${language.displayName}');
    print('Requested locale: ${language.locale}');
    print('Matching voices: ${matchingVoices.length}');

    for (final voice in matchingVoices) {
      print('${voice.name} - ${voice.locale}');
    }

    if (matchingVoices.isNotEmpty) {
      final selected = matchingVoices.first.copyWith(
        speechRate: 0.55,
        pitch: 1.0,
        volume: 1.0,
      );

      final result = await _tts.setLanguage(selected.locale);

      if (result != 1 && result != true) {
        throw StateError('Unable to set ${selected.locale}');
      }

      // Explicitly select the matching language voice.
      await setVoice(selected);

      print('Selected voice: ${selected.name}');
      print('Selected locale: ${selected.locale}');
    } else {
      // Check if the engine supports the language
      // even when no selectable voices are listed.
      final available = await _tts.isLanguageAvailable(language.locale);

      if (available != true) {
        throw StateError(
          '${language.displayName} voice is not '
          'installed or supported on this device.',
        );
      }

      final result = await _tts.setLanguage(language.locale);

      if (result != 1 && result != true) {
        throw StateError('Unable to select ${language.displayName}.');
      }

      _selectedVoice = null;
    }

    await _tts.setSpeechRate(0.55);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);

    print('==================================');
  }

  String _normalizeLocale(String locale) {
    return locale.replaceAll('_', '-').toLowerCase();
  }

  // ==========================================
  // AVAILABLE VOICES
  // ==========================================

  @override
  Future<List<VoiceProfile>> getAvailableVoices() async {
    if (!await initialize()) {
      return [];
    }

    final dynamic response = await _tts.getVoices;

    if (response is! List) {
      return [];
    }

    final profiles = <VoiceProfile>[];

    for (final item in response) {
      if (item is! Map) continue;

      final name = item['name']?.toString() ?? '';

      final locale = item['locale']?.toString() ?? '';

      final identifier = item['identifier']?.toString() ?? name;

      if (name.isEmpty || locale.isEmpty) {
        continue;
      }

      final gender = item['gender']?.toString().toLowerCase();

      VoiceGender voiceGender = VoiceGender.unknown;

      if (gender == 'female') {
        voiceGender = VoiceGender.female;
      } else if (gender == 'male') {
        voiceGender = VoiceGender.male;
      }

      final networkRequired =
          item['network_required']?.toString().toLowerCase() == 'true';

      profiles.add(
        VoiceProfile(
          id: identifier,

          name: name,

          providerId: providerId,

          locale: locale.replaceAll('_', '-'),

          gender: voiceGender,

          requiresInternet: networkRequired,
        ),
      );
    }

    return profiles;
  }

  // ==========================================
  // SELECT VOICE
  // ==========================================

  @override
  Future<void> setVoice(VoiceProfile profile) async {
    if (!await initialize()) {
      throw StateError('TTS is unavailable.');
    }

    if (profile.providerId != providerId) {
      throw ArgumentError('Voice does not belong to this provider.');
    }

    if (_isSpeaking) {
      throw StateError('Stop speaking before changing voice.');
    }

    final result = await _tts.setVoice({
      'name': profile.name,
      'locale': profile.locale,
      'identifier': profile.id,
    });

    if (result != 1 && result != true) {
      throw StateError('Unable to select voice: ${profile.name}');
    }

    await _tts.setSpeechRate(profile.speechRate.clamp(0.0, 1.0).toDouble());

    await _tts.setPitch(profile.pitch.clamp(0.5, 2.0).toDouble());

    await _tts.setVolume(profile.volume.clamp(0.0, 1.0).toDouble());

    _selectedVoice = profile;
  }

  // ==========================================
  // SPEAK
  // ==========================================

  @override
  Future<void> speak(String text) async {
    if (_disposed) {
      throw StateError('TTS provider disposed.');
    }

    if (text.trim().isEmpty) return;

    if (!await initialize()) {
      throw StateError('TTS initialization failed.');
    }

    if (_activeSpeech != null) {
      throw StateError('Assistant is already speaking.');
    }

    final operation = ++_operationId;

    final completer = Completer<void>();

    _activeSpeech = completer;
    _isSpeaking = true;

    _emitStatus(VoiceTtsStatus.speaking);

    // Attach error handling before starting playback.
    final playback = completer.future.timeout(const Duration(seconds: 60));

    unawaited(_performSpeech(text, operation, completer));

    try {
      await playback;

      if (operation != _operationId || _disposed) {
        throw StateError('Voice playback cancelled.');
      }

      _emitStatus(VoiceTtsStatus.completed);
    } on TimeoutException {
      await stop();

      _emitStatus(VoiceTtsStatus.error);

      rethrow;
    } finally {
      if (operation == _operationId) {
        _activeSpeech = null;
        _isSpeaking = false;
      }
    }
  }

  Future<void> _performSpeech(
    String text,
    int operation,
    Completer<void> completer,
  ) async {
    try {
      final result = await _tts.speak(text);

      if (completer.isCompleted) return;

      if (operation != _operationId ||
          _disposed ||
          (result != 1 && result != true)) {
        throw StateError('Voice playback failed or cancelled.');
      }

      completer.complete();
    } catch (e, stackTrace) {
      if (!completer.isCompleted) {
        completer.completeError(e, stackTrace);
      }
    }
  }

  // ==========================================
  // STOP
  // ==========================================

  @override
  Future<void> stop() async {
    if (_disposed) return;

    _operationId++;

    final active = _activeSpeech;

    _activeSpeech = null;
    _isSpeaking = false;

    if (active != null && !active.isCompleted) {
      active.completeError(StateError('Voice playback cancelled.'));
    }

    try {
      await _tts.stop();
    } finally {
      _emitStatus(VoiceTtsStatus.stopped);
    }
  }

  // ==========================================
  // STATUS
  // ==========================================

  void _emitStatus(VoiceTtsStatus status) {
    if (_disposed || _statusController.isClosed) {
      return;
    }

    _statusController.add(status);
  }

  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  Future<void> dispose() async {
    if (_disposed) return;

    try {
      await stop();
    } finally {
      _disposed = true;

      await _statusController.close();
    }
  }
}
