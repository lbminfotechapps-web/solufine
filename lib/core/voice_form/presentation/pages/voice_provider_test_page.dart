import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/providers/native_speech_provider.dart';
import '../../data/providers/native_tts_provider.dart';

import '../../domain/entities/voice_profile.dart';
import '../../domain/entities/voice_speech_result.dart';
import '../../domain/enums/voice_language.dart';
import '../../domain/providers/tts_provider.dart';

class VoiceProviderTestPage extends StatefulWidget {
  const VoiceProviderTestPage({super.key});

  @override
  State<VoiceProviderTestPage> createState() => _VoiceProviderTestPageState();
}

class _VoiceProviderTestPageState extends State<VoiceProviderTestPage>
    with WidgetsBindingObserver {
  final NativeSpeechProvider _speechProvider = NativeSpeechProvider();

  final NativeTtsProvider _ttsProvider = NativeTtsProvider();

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  VoiceLanguage _language = VoiceLanguage.english;

  List<VoiceProfile> _voices = [];

  VoiceProfile? _selectedVoice;

  bool _ready = false;
  bool _busy = false;
  bool _speaking = false;
  bool _listening = false;

  double _soundLevel = 0;

  String _recognizedText = '';

  String _status = 'Initializing voice services...';

  int _sessionCounter = 0;

  String? _activeSessionId;

  bool get _working => _busy || _speaking || _listening;

  // ==========================================
  // INITIALIZATION
  // ==========================================

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _subscribeToProviders();

    // Request microphone access when Start is tapped.
    _initializeTts();
  }

  Future<void> _initializeTts() async {
    try {
      final available = await _ttsProvider.initialize();

      if (!available) {
        throw StateError('TTS is unavailable.');
      }

      await _ttsProvider.setLanguage(_language);

      await _loadVoices();

      if (!mounted) return;

      setState(() {
        _ready = true;
        _status = 'Ready to start';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _ready = false;
        _status = 'Initialization failed: $e';
      });
    }
  }

  // ==========================================
  // PROVIDER STREAMS
  // ==========================================

  void _subscribeToProviders() {
    _subscriptions.add(
      _speechProvider.results.listen((result) {
        if (!mounted || result.sessionId != _activeSessionId) {
          return;
        }

        setState(() {
          _recognizedText = result.text;

          if (result.isFinal) {
            _status = 'Answer recognized';
          }
        });

        debugPrint('VOICE TEXT: ${result.text}');

        debugPrint('FINAL RESULT: ${result.isFinal}');
      }),
    );

    _subscriptions.add(
      _speechProvider.events.listen((event) {
        if (!mounted ||
            _activeSessionId == null ||
            event.sessionId != _activeSessionId) {
          return;
        }

        debugPrint('SPEECH STATUS: ${event.status.name}');

        setState(() {
          switch (event.status) {
            case VoiceSpeechStatus.listening:
              _listening = true;

              _status = 'Listening to your answer...';

              break;

            case VoiceSpeechStatus.speechEnded:
              _listening = false;
              _soundLevel = 0;

              _status = _recognizedText.isEmpty
                  ? 'No answer recognized'
                  : 'Answer recognized';

              break;

            case VoiceSpeechStatus.stopped:
              _listening = false;
              _soundLevel = 0;

              break;

            case VoiceSpeechStatus.noSpeech:
              _listening = false;
              _soundLevel = 0;

              _status = 'No speech detected. Try again.';

              break;

            case VoiceSpeechStatus.error:
              _listening = false;
              _soundLevel = 0;

              _status = event.message ?? 'Speech error';

              break;

            default:
              break;
          }
        });
      }),
    );

    _subscriptions.add(
      _speechProvider.soundLevels.listen((level) {
        if (!mounted || !_listening) return;

        setState(() {
          _soundLevel = level;
        });
      }),
    );

    _subscriptions.add(
      _ttsProvider.statusStream.listen((status) {
        if (!mounted) return;

        debugPrint('TTS STATUS: ${status.name}');

        setState(() {
          _speaking = status == VoiceTtsStatus.speaking;

          if (_speaking) {
            _status = 'Assistant is speaking...';
          }
        });
      }),
    );
  }

  // ==========================================
  // LOAD AVAILABLE VOICES
  // ==========================================

  Future<void> _loadVoices() async {
    final allVoices = await _ttsProvider.getAvailableVoices();

    final languageCode = _language.locale.toLowerCase().split('-').first;

    final filtered = allVoices.where((voice) {
      return voice.locale.replaceAll('_', '-').toLowerCase().split('-').first ==
          languageCode;
    }).toList();

    final activeVoice = _ttsProvider.selectedVoice;

    VoiceProfile? selected;

    if (activeVoice != null) {
      for (final voice in filtered) {
        if (voice.id == activeVoice.id && voice.locale == activeVoice.locale) {
          selected = voice;
          break;
        }
      }
    }

    if (!mounted) return;

    setState(() {
      _voices = filtered;
      _selectedVoice = selected;
    });
  }

  // ==========================================
  // CHANGE LANGUAGE
  // ==========================================

  Future<void> _changeLanguage(VoiceLanguage language) async {
    if (_working) return;

    setState(() {
      _busy = true;
      _ready = false;
      _recognizedText = '';
      _selectedVoice = null;
      _status = 'Changing language...';
    });

    try {
      await _speechProvider.cancel();

      await _ttsProvider.stop();

      // Set the new TTS language and voice.
      await _ttsProvider.setLanguage(language);

      if (!mounted) return;

      setState(() {
        _language = language;
      });

      await _loadVoices();

      if (!mounted) return;

      setState(() {
        _ready = true;

        _status = '${language.displayName} language selected';
      });

      debugPrint('Selected language: ${language.locale}');

      debugPrint('Current question: $_question');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _ready = false;

        _status = 'Language change failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  // ==========================================
  // CHANGE VOICE
  // ==========================================

  Future<void> _changeVoice(VoiceProfile? voice) async {
    if (voice == null || _working) return;

    setState(() {
      _busy = true;
    });

    try {
      await _ttsProvider.setVoice(voice);

      if (!mounted) return;

      setState(() {
        _selectedVoice = voice;

        _status = 'Voice selected: ${voice.name}';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'Unable to change voice: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  // ==========================================
  // QUESTION TRANSLATIONS
  // ==========================================

  String get _question {
    switch (_language) {
      case VoiceLanguage.english:
        return 'Hello. Please tell me your name.';

      case VoiceLanguage.hindi:
        return 'नमस्कार। कृपया अपना नाम बताइए।';

      case VoiceLanguage.marathi:
        return 'नमस्कार. कृपया तुमचे नाव सांगा.';
    }
  }

  // ==========================================
  // START VOICE ASSISTANT
  // ==========================================

  Future<void> _startAssistant() async {
    if (!_ready || _working) return;

    final sessionId = 'voice_test_${++_sessionCounter}';

    setState(() {
      _busy = true;
      _recognizedText = '';
      _activeSessionId = sessionId;
      _status = 'Preparing voice assistant...';
    });

    bool isSessionActive() {
      return mounted && _activeSessionId == sessionId;
    }

    try {
      // Initialize speech recognition.
      final available = await _speechProvider.initialize();

      if (!isSessionActive()) return;

      if (!available) {
        throw StateError(
          'Speech recognition unavailable. '
          'Check microphone permission.',
        );
      }

      // Check speech recognition language availability.
      final locales = await _speechProvider.getSupportedLocales();

      final requestedLanguage = _language.locale.split('-').first.toLowerCase();

      final languageSupported = locales.any((locale) {
        return locale.replaceAll('_', '-').split('-').first.toLowerCase() ==
            requestedLanguage;
      });

      if (!isSessionActive()) return;

      if (!languageSupported) {
        throw StateError(
          '${_language.displayName} speech recognition '
          'is not available on this device.',
        );
      }

      await _speechProvider.cancel();
      await _ttsProvider.stop();

      if (!isSessionActive()) return;

      // Ensure the current language is applied.
      await _ttsProvider.setLanguage(_language);

      if (!isSessionActive()) return;

      // Restore manually selected voice.
      if (_selectedVoice != null) {
        await _ttsProvider.setVoice(_selectedVoice!.copyWith(speechRate: 0.55));
      }

      if (!isSessionActive()) return;

      debugPrint('Speaking language: ${_language.locale}');

      debugPrint('Speaking question: $_question');

      setState(() {
        _status = 'Assistant is speaking...';
      });

      // Speak and wait for complete playback.
      await _ttsProvider.speak(_question);

      if (!isSessionActive()) return;

      // Give Android audio services time to transition
      // from speaker output to microphone input.
      await Future<void>.delayed(const Duration(milliseconds: 500));

      if (!isSessionActive()) return;

      setState(() {
        _status = 'Activating microphone...';
      });

      // Start speech recognition.
      await _speechProvider.startListening(
        sessionId: sessionId,

        language: _language,

        listenFor: const Duration(seconds: 60),

        pauseFor: const Duration(seconds: 5),

        partialResults: true,
      );

      if (!isSessionActive()) {
        await _speechProvider.cancel();
        return;
      }

      setState(() {
        _listening = _speechProvider.isListening;

        _status = _listening
            ? 'Listening... Please speak now.'
            : 'Waiting for microphone...';
      });
    } catch (e) {
      if (!isSessionActive()) return;

      debugPrint('VOICE ASSISTANT ERROR: $e');

      setState(() {
        _status = 'Voice error: $e';
        _speaking = false;
        _listening = false;
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  // ==========================================
  // FINISH ANSWER
  // ==========================================

  Future<void> _finishAnswer() async {
    await _speechProvider.stopListening();
  }

  // ==========================================
  // CANCEL
  // ==========================================

  Future<void> _cancelAssistant() async {
    _activeSessionId = null;

    try {
      await _ttsProvider.stop();

      await _speechProvider.cancel();
    } catch (e) {
      debugPrint('Cancel error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _speaking = false;
          _listening = false;
          _soundLevel = 0;

          _status = 'Voice session stopped';
        });
      }
    }
  }

  // ==========================================
  // APP LIFECYCLE
  // ==========================================

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_cancelAssistant());
    }
  }

  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _activeSessionId = null;

    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }

    unawaited(_speechProvider.dispose());

    unawaited(_ttsProvider.dispose());

    super.dispose();
  }

  // ==========================================
  // MAIN UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Voice Assistant Test')),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              // ==================================
              // LANGUAGE
              // ==================================
              DropdownButtonFormField<VoiceLanguage>(
                value: _language,

                decoration: const InputDecoration(
                  labelText: 'Language',

                  prefixIcon: Icon(Icons.language),

                  border: OutlineInputBorder(),
                ),

                items: VoiceLanguage.values.map((language) {
                  return DropdownMenuItem(
                    value: language,

                    child: Text(language.displayName),
                  );
                }).toList(),

                onChanged: _working
                    ? null
                    : (language) {
                        if (language != null) {
                          _changeLanguage(language);
                        }
                      },
              ),

              const SizedBox(height: 16),

              // ==================================
              // CUSTOM VOICE
              // ==================================
              DropdownButtonFormField<VoiceProfile>(
                key: ValueKey(_language.locale),

                value: _selectedVoice,

                isExpanded: true,

                decoration: const InputDecoration(
                  labelText: 'Assistant Voice',

                  prefixIcon: Icon(Icons.record_voice_over),

                  border: OutlineInputBorder(),
                ),

                hint: const Text('Default device voice'),

                items: _voices.map((voice) {
                  return DropdownMenuItem(
                    value: voice,

                    child: Text(
                      '${voice.name} '
                      '(${voice.locale})',

                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),

                onChanged: _working ? null : _changeVoice,
              ),

              const SizedBox(height: 8),

              Text(
                '${_voices.length} voices available',

                style: TextStyle(
                  fontSize: 12,

                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 35),

              // ==================================
              // MICROPHONE
              // ==================================
              Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),

                  width: 110,
                  height: 110,

                  decoration: BoxDecoration(
                    shape: BoxShape.circle,

                    color: _listening
                        ? Colors.green.withValues(alpha: 0.12)
                        : color.withValues(alpha: 0.10),
                  ),

                  child: Icon(
                    _speaking ? Icons.volume_up_rounded : Icons.mic_rounded,

                    size: 55,

                    color: _listening ? Colors.green : color,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ==================================
              // STATUS
              // ==================================
              Text(
                _status,

                textAlign: TextAlign.center,

                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 20),

              // ==================================
              // VOICE ACTIVITY INDICATOR
              // ==================================
              _VoiceLevelIndicator(level: _soundLevel, active: _listening),

              const SizedBox(height: 24),

              // ==================================
              // CURRENT QUESTION
              // ==================================
              const Text(
                'Current Question',

                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),

              const SizedBox(height: 8),

              Text(
                _question,

                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 25),

              // ==================================
              // RECOGNIZED ANSWER
              // ==================================
              Container(
                constraints: const BoxConstraints(minHeight: 120),

                padding: const EdgeInsets.all(16),

                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),

                  border: Border.all(color: Theme.of(context).dividerColor),
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      'Recognized Answer',

                      style: TextStyle(fontSize: 13, color: color),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      _recognizedText.isEmpty
                          ? 'Your answer will appear here'
                          : _recognizedText,

                      style: const TextStyle(fontSize: 17),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // ==================================
              // START BUTTON
              // ==================================
              SizedBox(
                height: 50,

                child: ElevatedButton.icon(
                  onPressed: _ready && !_working ? _startAssistant : null,

                  icon: const Icon(Icons.mic),

                  label: const Text('Start Voice Assistant'),
                ),
              ),

              const SizedBox(height: 12),

              // ==================================
              // FINISH ANSWER
              // ==================================
              OutlinedButton.icon(
                onPressed: _listening ? _finishAnswer : null,

                icon: const Icon(Icons.check_circle_outline),

                label: const Text('Finish Answer'),
              ),

              const SizedBox(height: 8),

              // ==================================
              // CANCEL
              // ==================================
              TextButton.icon(
                onPressed: _working ? _cancelAssistant : null,

                icon: const Icon(Icons.close),

                label: const Text('Cancel Voice Session'),
              ),

              if (!_ready)
                TextButton(
                  onPressed: _initializeTts,

                  child: const Text('Retry Initialization'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// MICROPHONE ACTIVITY INDICATOR
// ==========================================

class _VoiceLevelIndicator extends StatelessWidget {
  final double level;
  final bool active;

  const _VoiceLevelIndicator({required this.level, required this.active});

  @override
  Widget build(BuildContext context) {
    // Sound level scales vary across devices.
    // This is a visual indicator, not actual VAD.
    final intensity = active
        ? (level.abs() / 10).clamp(0.1, 1.0).toDouble()
        : 0.0;

    return SizedBox(
      height: 55,

      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,

        children: List.generate(21, (index) {
          final wave = math.sin(index * 0.85).abs();

          final height = active ? 5.0 + wave * intensity * 45.0 : 5.0;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 100),

            margin: const EdgeInsets.symmetric(horizontal: 2),

            width: 4,

            height: height,

            decoration: BoxDecoration(
              color: active ? Colors.green : Colors.grey.shade400,

              borderRadius: BorderRadius.circular(5),
            ),
          );
        }),
      ),
    );
  }
}
