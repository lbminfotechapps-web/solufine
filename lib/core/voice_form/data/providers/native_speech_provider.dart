import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../domain/entities/voice_speech_result.dart';
import '../../domain/enums/voice_language.dart';
import '../../domain/providers/speech_provider.dart';

class NativeSpeechProvider implements SpeechProvider {
  final stt.SpeechToText _speech = stt.SpeechToText();

  final StreamController<VoiceSpeechResult> _resultController =
      StreamController<VoiceSpeechResult>.broadcast();

  final StreamController<VoiceSpeechEvent> _eventController =
      StreamController<VoiceSpeechEvent>.broadcast();

  final StreamController<double> _soundController =
      StreamController<double>.broadcast();

  bool _initialized = false;
  bool _disposed = false;
  bool _starting = false;

  String? _activeSessionId;

  @override
  String get providerId => 'native_speech';

  @override
  bool get supportsContinuousListening => false;

  @override
  bool get isListening => _speech.isListening;

  @override
  Stream<VoiceSpeechResult> get results => _resultController.stream;

  @override
  Stream<VoiceSpeechEvent> get events => _eventController.stream;

  @override
  Stream<double> get soundLevels => _soundController.stream;

  // ==========================================
  // INITIALIZE
  // ==========================================

  @override
  Future<bool> initialize() async {
    if (_disposed) return false;

    if (_initialized) return true;

    _emitEvent(VoiceSpeechStatus.initializing);

    try {
      _initialized = await _speech.initialize(
        debugLogging: true,

        onStatus: _handleStatus,

        onError: (error) {
          if (_disposed || _activeSessionId == null) {
            return;
          }

          final code = error.errorMsg;

          if (code == 'error_no_match' || code == 'error_speech_timeout') {
            _emitEvent(
              VoiceSpeechStatus.noSpeech,
              message: 'No speech recognized.',
              errorCode: code,
            );
          } else {
            _emitEvent(VoiceSpeechStatus.error, message: code, errorCode: code);
          }
        },
      );

      _emitEvent(
        _initialized ? VoiceSpeechStatus.ready : VoiceSpeechStatus.unavailable,
      );

      return _initialized;
    } catch (e) {
      _emitEvent(VoiceSpeechStatus.error, message: e.toString());

      return false;
    }
  }

  // ==========================================
  // SUPPORTED LANGUAGES
  // ==========================================

  @override
  Future<List<String>> getSupportedLocales() async {
    if (!_initialized) return [];

    final locales = await _speech.locales();

    return locales.map((locale) => locale.localeId).toList();
  }

  String _normalizeLocale(String locale) {
    return locale.replaceAll('_', '-').toLowerCase();
  }

  Future<String> _resolveLocale(VoiceLanguage language) async {
    final locales = await getSupportedLocales();

    final requested = _normalizeLocale(language.locale);

    final languageCode = requested.split('-').first;

    print('========== SPEECH LOCALES ==========');
    print('Requested locale: ${language.locale}');

    for (final locale in locales) {
      print('Available locale: $locale');
    }

    // First priority: exact locale.
    for (final locale in locales) {
      if (_normalizeLocale(locale) == requested) {
        print('Exact locale selected: $locale');
        return locale;
      }
    }

    // Second priority: same language.
    for (final locale in locales) {
      final code = _normalizeLocale(locale).split('-').first;

      if (code == languageCode) {
        print('Matching locale selected: $locale');
        return locale;
      }
    }

    print('Language unavailable: ${language.displayName}');

    throw StateError(
      '${language.displayName} speech recognition '
      'is not available on this device.',
    );
  }
  // ==========================================
  // START LISTENING
  // ==========================================

  @override
  Future<void> startListening({
    required String sessionId,
    required VoiceLanguage language,
    required Duration listenFor,
    required Duration pauseFor,
    bool partialResults = true,
  }) async {
    if (_disposed) {
      throw StateError('Speech provider disposed.');
    }

    if (_starting) {
      throw StateError('Speech recognition is starting.');
    }

    _starting = true;

    try {
      final available = await initialize();

      if (!available) {
        throw StateError('Speech recognition is unavailable.');
      }

      if (_speech.isListening) {
        await cancel();
      }

      final localeId = await _resolveLocale(language);

      if (_disposed) return;

      _activeSessionId = sessionId;

      await _speech.listen(
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,

          cancelOnError: false,

          onDevice: false,

          listenMode: stt.ListenMode.dictation,

          localeId: localeId,

          listenFor: listenFor,

          pauseFor: pauseFor,

          autoPunctuation: false,
        ),

        onResult: (result) {
          if (_disposed || _activeSessionId != sessionId) {
            return;
          }

          final speechResult = VoiceSpeechResult(
            text: result.recognizedWords,

            sessionId: sessionId,

            isFinal: result.finalResult,

            confidence: result.hasConfidenceRating ? result.confidence : null,

            locale: localeId,

            timestamp: DateTime.now(),
          );

          if (!_resultController.isClosed) {
            _resultController.add(speechResult);
          }
        },

        onSoundLevelChange: (level) {
          if (_disposed || _activeSessionId != sessionId) {
            return;
          }

          if (!_soundController.isClosed) {
            _soundController.add(level);
          }
        },
      );
    } catch (e) {
      _emitEvent(VoiceSpeechStatus.error, message: e.toString());

      _activeSessionId = null;

      rethrow;
    } finally {
      _starting = false;
    }
  }

  // ==========================================
  // STATUS HANDLING
  // ==========================================

  void _handleStatus(String status) {
    if (_disposed || _activeSessionId == null) {
      return;
    }

    switch (status) {
      case 'listening':
        _emitEvent(VoiceSpeechStatus.listening);
        break;

      case 'notListening':
        _emitEvent(VoiceSpeechStatus.stopped);
        break;

      case 'done':
        _emitEvent(VoiceSpeechStatus.speechEnded);
        break;
    }
  }

  void _emitEvent(
    VoiceSpeechStatus status, {
    String? message,
    String? errorCode,
  }) {
    if (_disposed || _eventController.isClosed) {
      return;
    }

    _eventController.add(
      VoiceSpeechEvent(
        status: status,
        sessionId: _activeSessionId,
        message: message,
        errorCode: errorCode,
      ),
    );
  }

  // ==========================================
  // STOP LISTENING
  // ==========================================

  @override
  Future<void> stopListening() async {
    if (_disposed || !_initialized) return;

    await _speech.stop();
  }

  // ==========================================
  // CANCEL LISTENING
  // ==========================================

  @override
  Future<void> cancel() async {
    if (_disposed) return;

    _emitEvent(VoiceSpeechStatus.stopped);

    _activeSessionId = null;

    if (_initialized) {
      await _speech.cancel();
    }
  }

  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  Future<void> dispose() async {
    if (_disposed) return;

    _disposed = true;
    _activeSessionId = null;

    try {
      if (_initialized) {
        await _speech.cancel();
      }
    } finally {
      await _resultController.close();
      await _eventController.close();
      await _soundController.close();
    }
  }
}
