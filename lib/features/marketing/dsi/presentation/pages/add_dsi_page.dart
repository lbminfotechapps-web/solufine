import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:solufine/core/utility/image_compression.dart';
import 'package:intl/intl.dart';
import 'package:solufine/core/router/app_router.dart';

import 'package:solufine/core/theme/app_theme_context.dart';
import 'package:solufine/core/secure_storage/secure_storage.dart';
import 'package:solufine/core/theme/typography/app_text_styles.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';

import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:characters/characters.dart';

import '../../domain/entities/dsi_entity.dart';
import '../bloc/dsi_bloc.dart';
import '../widgets/dsi_widgets.dart';
import 'dart:async';
class AddDsiPage extends StatefulWidget {
  const AddDsiPage({super.key});

  @override
  State<AddDsiPage> createState() => _AddDsiPageState();
}

class _AddDsiPageState extends State<AddDsiPage> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final _saveTimeCtrl = TextEditingController();
  final _saveMoneyCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

// =====================================================
// SPEECH TO TEXT VARIABLES
// =====================================================

final stt.SpeechToText _speech = stt.SpeechToText();

bool _speechEnabled = false;
bool _isListening = false;
bool _speechBusy = false;
bool _disposed = false;

int _voiceSession = 0;

String _selectedLanguage = 'en_IN';
String _previousDescription = '';



Timer? _silenceTimer;
bool _hasSpoken = false;
bool _isStoppingSpeech = false;
String _lastRecognizedWords = '';
static const Duration _silenceDuration =Duration(seconds: 2);
static const double _speechThreshold = 3.0;


static const int _descriptionLimit = 1000;

// final Map<String, String> _languages = {
//   'en_IN': 'English',
//   'hi_IN': 'हिंदी',
//   'mr_IN': 'मराठी',
// };

final Map<String, String> _languages = {
  'en_IN': 'English',
 
};

bool get _voiceActive =>
    _isListening || _speechBusy || _speech.isListening;

 //=====================================================   

  String _userId = '';
  String? _effectiveness;
  String? _photoPath;

  DateTime _date = DateTime.now();

  bool _pickingImage = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    try {
      // Adjust this call only if your existing
      // SecureStorage exposes a different method.
      final user = await SecureStorage.instance.getUserData();

      if (!mounted) return;

      setState(() {
        _userId = user?['user_id']?.toString() ?? '';
      });
    } catch (e) {
      _showMessage('Unable to read logged-in user.');
    }
  }

  // @override
  // void dispose() {
  //   _saveTimeCtrl.dispose();
  //   _saveMoneyCtrl.dispose();
  //   _descriptionCtrl.dispose();
  //   super.dispose();
  // }

// INITIALIZE SPEECH RECOGNITION

// @override
// void dispose() {
//   _disposed = true;
//   _voiceSession++;
//   // Stop microphone when page is closed.
//   _speech.cancel();

//   _saveTimeCtrl.dispose();
//   _saveMoneyCtrl.dispose();
//   _descriptionCtrl.dispose();

//   super.dispose();
// }


@override
void dispose() {
  _disposed = true;
  _voiceSession++;
  // Cancel silence timer.
  _silenceTimer?.cancel();
  // Stop microphone.
  _speech.cancel();


  _saveTimeCtrl.dispose();
  _saveMoneyCtrl.dispose();
  _descriptionCtrl.dispose();

  super.dispose();
}


  void _showMessage(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
      );
  }



// =====================================================
// INITIALIZE SPEECH RECOGNITION
// =====================================================

Future<bool> _initializeSpeech() async {
  if (_speechEnabled) return true;

  try {
    _speechEnabled = await _speech.initialize(
      debugLogging: true,

      options: [
        stt.SpeechToText.androidNoBluetooth,
      ],

     
        onStatus: (status) {
  debugPrint('SPEECH STATUS: $status');

  if (!mounted || _disposed) return;

  if (status == 'listening') {
    setState(() {
      _isListening = true;
    });
  } else if (status == 'done' ||
      status == 'notListening') {

    _silenceTimer?.cancel();

    setState(() {
      _isListening = false;
    });

    debugPrint('LISTENING COMPLETED');
  }
},


      onError: (error) {
        debugPrint(
          'SPEECH ERROR: ${error.errorMsg}',
        );

        if (!mounted || _disposed) return;

        setState(() {
          _isListening = false;
        });

        switch (error.errorMsg) {
          case 'error_no_match':
            _showMessage(
              'No speech recognized. Please try again.',
            );
            break;

          case 'error_speech_timeout':
            _showMessage(
              'No voice detected. Please try again.',
            );
            break;

          case 'error_permission':
          case 'error_insufficient_permissions':
            _showMessage(
              'Please allow microphone permission.',
            );
            break;

          case 'error_network':
          case 'error_network_timeout':
            _showMessage(
              'Please check your internet connection.',
            );
            break;

          case 'error_language_not_supported':
          case 'error_language_unavailable':
            _showMessage(
              'Selected language is not available.',
            );
            break;

          default:
            _showMessage(
              'Voice recognition error: ${error.errorMsg}',
            );
        }
      },
    );

    if (!mounted || _disposed) return false;

    if (!_speechEnabled) {
      _showMessage(
        'Speech recognition is unavailable. '
        'Please check microphone permission.',
      );
    }

    return _speechEnabled;
  } catch (e) {
    debugPrint('SPEECH INITIALIZE ERROR: $e');

    if (mounted && !_disposed) {
      _showMessage(
        'Unable to initialize voice recognition.',
      );
    }

    return false;
  }
}

// =====================================================
// GET SUPPORTED LANGUAGE
// =====================================================


Future<String> _getSpeechLocale() async {
  final requestedLocale =
      _selectedLanguage.replaceAll('_', '-');

  try {
    final locales = await _speech.locales();

    debugPrint('====== AVAILABLE LANGUAGES ======');

    for (final locale in locales) {
      debugPrint('${locale.name}: ${locale.localeId}');
    }

    debugPrint('=================================');

    // Check if selected language is available.
    for (final locale in locales) {
      final availableLocale =
          locale.localeId.replaceAll('_', '-');

      if (availableLocale.toLowerCase() ==
          requestedLocale.toLowerCase()) {
        debugPrint('MATCHED LOCALE: ${locale.localeId}');

        return locale.localeId;
      }
    }
  } catch (e) {
    debugPrint('LOCALE FETCH ERROR: $e');
  }

  // Attempt selected language directly.
  debugPrint('FALLBACK LOCALE: $requestedLocale');

  return requestedLocale;
}

// =====================================================
// START LISTENING
// =====================================================

// Future<void> _startListening() async {
//   if (_voiceActive || _disposed) return;

//   if (_descriptionCtrl.text.characters.length >=
//       _descriptionLimit) {
//     _showMessage(
//       'Maximum 1000 characters allowed.',
//     );
//     return;
//   }

//   // Close keyboard before voice typing.
//   FocusScope.of(context).unfocus();

//   setState(() {
//     _speechBusy = true;
//   });

//   final session = ++_voiceSession;

//   try {
//     final available = await _initializeSpeech();

//     if (!mounted || _disposed || !available) {
//       return;
//     }

//     final localeId = await _getSpeechLocale();

//    if (!mounted || _disposed) return;

//    debugPrint('REQUESTED SPEECH LOCALE: $localeId');

//     // Save existing description.
//     _previousDescription =
//         _descriptionCtrl.text.trim();

//     debugPrint('SELECTED LANGUAGE: $localeId');

//     setState(() {
//       _isListening = true;
//     });

   
//   await _speech.listen(
//   //   listenOptions: stt.SpeechListenOptions(
//   //   localeId: localeId,
//   //   listenFor: const Duration(seconds: 60),
//   //   pauseFor: const Duration(seconds: 5),
//   //   partialResults: true,
//   //   cancelOnError: true,
//   //   onDevice: false,
//   //   listenMode: stt.ListenMode.dictation,
//   // ),
     

// listenOptions: stt.SpeechListenOptions(
//   localeId: localeId,
//   listenFor: const Duration(seconds: 60),
//   pauseFor: const Duration(seconds: 2),
//   partialResults: true,
//   cancelOnError: true,
//   onDevice: false,
//   listenMode: stt.ListenMode.dictation,
// ),  
//       onResult: (result) {
//         if (!mounted ||
//             _disposed ||
//             session != _voiceSession) {
//           return;
//         }

//         final recognizedWords =
//             result.recognizedWords.trim();

//         if (recognizedWords.isEmpty) return;

//         String updatedText =
//             _previousDescription.isEmpty
//                 ? recognizedWords
//                 : '$_previousDescription $recognizedWords';

//         // Maintain the 1000-character limit.
//         if (updatedText.characters.length >
//             _descriptionLimit) {
//           updatedText = updatedText.characters
//               .take(_descriptionLimit)
//               .toString();
//         }

//         // Update description text automatically.
//         _descriptionCtrl.value = TextEditingValue(
//           text: updatedText,

//           selection: TextSelection.collapsed(
//             offset: updatedText.length,
//           ),
//         );

//         debugPrint(
//           'SPEECH RESULT RECEIVED',
//         );

//         if (updatedText.characters.length >=
//             _descriptionLimit) {
//           _stopListening();
//         }
//       },
//     );

//     if (!mounted || _disposed) return;

//     setState(() {
//       _isListening = _speech.isListening;
//     });
//   } catch (e) {
//     debugPrint('START LISTENING ERROR: $e');

//     if (!mounted || _disposed) return;

//     setState(() {
//       _isListening = false;
//     });

//     _showMessage(
//       'Unable to start voice recognition.',
//     );
//   } finally {
//     if (mounted && !_disposed) {
//       setState(() {
//         _speechBusy = false;
//       });
//     }
//   }
// }


Future<void> _startListening() async {
  if (_voiceActive || _disposed || _pickingImage) return;

  if (_descriptionCtrl.text.characters.length >=
      _descriptionLimit) {
    _showMessage('Maximum 1000 characters allowed.');
    return;
  }

  FocusScope.of(context).unfocus();

  // Reset previous silence detection.
  _silenceTimer?.cancel();

  _hasSpoken = false;
  _isStoppingSpeech = false;
  _lastRecognizedWords = '';

  setState(() {
    _speechBusy = true;
  });

  final session = ++_voiceSession;

  try {
    final available = await _initializeSpeech();

    if (!mounted || _disposed || !available) {
      return;
    }

    final localeId = await _getSpeechLocale();

    if (!mounted || _disposed) return;

    _previousDescription =
        _descriptionCtrl.text.trim();

    debugPrint('SELECTED LANGUAGE: $localeId');

    setState(() {
      _isListening = true;
    });

    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 2),
        partialResults: true,
        cancelOnError: true,
        onDevice: false,
        listenMode: stt.ListenMode.dictation,
      ),

      // ==========================================
      // DETECT MICROPHONE SOUND LEVEL
      // ==========================================

      onSoundLevelChange: (level) {
        if (!mounted ||
            _disposed ||
            session != _voiceSession ||
            _isStoppingSpeech) {
          return;
        }

        debugPrint('SOUND LEVEL: $level');

        // Detect speaking activity.
        if (level > _speechThreshold) {
          _hasSpoken = true;

          // Restart timer while user is speaking.
          _restartSilenceTimer(session);
        }
      },

      // ==========================================
      // SPEECH RECOGNITION RESULT
      // ==========================================

      onResult: (result) {
        if (!mounted ||
            _disposed ||
            session != _voiceSession) {
          return;
        }

        final recognizedWords =
            result.recognizedWords.trim();

        if (recognizedWords.isEmpty) return;

        _hasSpoken = true;

        // Restart timer only for changed speech results.
        if (_lastRecognizedWords != recognizedWords) {
          _lastRecognizedWords = recognizedWords;

          _restartSilenceTimer(session);
        }

        String updatedText =
            _previousDescription.isEmpty
                ? recognizedWords
                : '$_previousDescription $recognizedWords';

        // Maintain maximum 1000 characters.
        if (updatedText.characters.length >
            _descriptionLimit) {
          updatedText = updatedText.characters
              .take(_descriptionLimit)
              .toString();
        }

        // Update Description field.
        _descriptionCtrl.value = TextEditingValue(
          text: updatedText,
          selection: TextSelection.collapsed(
            offset: updatedText.length,
          ),
        );

        debugPrint('SPEECH RESULT RECEIVED');

        // Stop when maximum character limit is reached.
        if (updatedText.characters.length >=
            _descriptionLimit) {
          _stopListening();
          return;
        }

        // Stop if final result is received.
        if (result.finalResult) {
          _silenceTimer?.cancel();

          debugPrint('FINAL RESULT RECEIVED');

          if (_speech.isListening) {
            _stopListening();
          } else if (mounted && !_disposed) {
            setState(() {
              _isListening = false;
            });
          }
        }
      },
    );

    if (!mounted || _disposed) return;

    setState(() {
      _isListening = _speech.isListening;
    });
  } catch (e) {
    _silenceTimer?.cancel();

    debugPrint('START LISTENING ERROR: $e');

    if (!mounted || _disposed) return;

    setState(() {
      _isListening = false;
    });

    _showMessage(
      'Unable to start voice recognition.',
    );
  } finally {
    if (mounted && !_disposed) {
      setState(() {
        _speechBusy = false;
      });
    }
  }
}



// =====================================================
// AUTOMATIC SILENCE DETECTION
// =====================================================

void _restartSilenceTimer(int session) {
  _silenceTimer?.cancel();

  if (!_hasSpoken || _isStoppingSpeech) return;

  _silenceTimer = Timer(_silenceDuration, () async {
    if (!mounted ||
        _disposed ||
        session != _voiceSession ||
        _isStoppingSpeech) {
      return;
    }

    if (_isListening || _speech.isListening) {
      debugPrint('SILENCE DETECTED - AUTO STOP');

      await _stopListening();
    }
  });
}


// =====================================================
// STOP LISTENING
// =====================================================

Future<void> _stopListening() async {
  if (_disposed ||
      !mounted ||
      _isStoppingSpeech) {
    return;
  }

  _isStoppingSpeech = true;

  // Cancel automatic silence timer.
  _silenceTimer?.cancel();

  debugPrint('STOPPING VOICE RECOGNITION');

  setState(() {
    _speechBusy = true;
  });

  try {
    if (_speech.isListening) {
      await _speech.stop();
    }
  } catch (e) {
    debugPrint('STOP LISTENING ERROR: $e');

    try {
      await _speech.cancel();
    } catch (e) {
      debugPrint('CANCEL SPEECH ERROR: $e');
    }
  } finally {
    _hasSpoken = false;
    _isStoppingSpeech = false;

    if (mounted && !_disposed) {
      setState(() {
        _isListening = false;
        _speechBusy = false;
      });
    }

    debugPrint('VOICE RECOGNITION STOPPED');
  }
}


// =====================================================
// TOGGLE MICROPHONE
// =====================================================

// Future<void> _toggleListening() async {
//   if (_speechBusy || _disposed) return;

//   if (_isListening || _speech.isListening) {
//     await _stopListening();
//   } else {
//     await _startListening();
//   }
// }

// =====================================================
// CHANGE VOICE LANGUAGE
// =====================================================

// void _changeLanguage(String language) {
//   if (_voiceActive) return;

//   setState(() {
//     _selectedLanguage = language;
//   });

//   debugPrint(
//     'VOICE LANGUAGE CHANGED: $_selectedLanguage',
//   );
// }




void _changeLanguage(String language) {
  if (_voiceActive || _disposed) return;

  if (_selectedLanguage == language) return;

  _silenceTimer?.cancel();

  setState(() {
    _selectedLanguage = language;

    _voiceSession++;

    _descriptionCtrl.clear();

    _previousDescription = '';
    _lastRecognizedWords = '';
    _hasSpoken = false;
  });

  debugPrint('VOICE LANGUAGE CHANGED: $_selectedLanguage');
}


// =====================================================





  // =====================================================
  // DATE PICKER
  // =====================================================

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (!mounted || selected == null) return;

    setState(() => _date = selected);
  }

  // =====================================================
  // CAMERA / GALLERY
  // =====================================================

  Future<ImageSource?> _chooseImageSource() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.cardBackgroundColor,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Upload DSI Photo',
                style: TextStyle(
                  color: context.primaryTextColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(
                  Icons.camera_alt_outlined,
                  color: context.primaryColor,
                ),
                title: const Text('Take Photo'),
                onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
              ),
              ListTile(
                leading: Icon(
                  Icons.photo_library_outlined,
                  color: context.primaryColor,
                ),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Future<void> _pickImage() async {
  //   if (_pickingImage) return;

 Future<void> _pickImage() async {
  if (_pickingImage || _voiceActive) return;

    final source = await _chooseImageSource();

    if (source == null || !mounted) return;

    setState(() => _pickingImage = true);

    try {
      final selected = await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1280,
        maxHeight: 1280,
      );

      if (!mounted || selected == null) return;

      final image = File(selected.path);

      if (!await image.exists()) {
        throw StateError('Selected image does not exist.');
      }

      final compressed = await ImageCompression.compressImage(image);

      if (!mounted) return;

      if (compressed == null || !await compressed.exists()) {
        throw StateError(
          'Unable to compress image. Please choose another photo.',
        );
      }

      if (!mounted) return;

      setState(() {
        _photoPath = compressed.path;
      });
    } catch (e) {
      _showMessage('Unable to select image: $e');
    } finally {
      if (mounted) {
        setState(() => _pickingImage = false);
      }
    }
  }

  // =====================================================
  // SUBMIT
  // =====================================================

  // void _submit() {
  //   final bloc = context.read<DsiBloc>();

  //   if (bloc.state.submitting || _pickingImage) return;

  //   FocusScope.of(context).unfocus();

  //   if (!_formKey.currentState!.validate()) return;

  //   if (_userId.isEmpty || _userId == '0') {
  //     _showMessage('Please log in again.');
  //     return;
  //   }

  //   if (_effectiveness == null) {
  //     _showMessage('Please select effectiveness.');
  //     return;
  //   }

  //   final entity = AddDsiEntity(
  //     userId: _userId,
  //     date: DateFormat('dd/MM/yyyy').format(_date),
  //     effectiveness: _effectiveness!,
  //     description: _descriptionCtrl.text.trim(),
  //     saveTime: _saveTimeCtrl.text.trim(),
  //     saveMoney: _saveMoneyCtrl.text.trim(),
  //     photoPath: _photoPath,
  //   );

  //   bloc.add(SubmitDsiEvent(entity));
  // }

  
void _submit() {
  final bloc = context.read<DsiBloc>();

  if (bloc.state.submitting ||
      _pickingImage ||
      _voiceActive) {
    return;
  }

  FocusScope.of(context).unfocus();

  if (!_formKey.currentState!.validate()) return;

  if (_userId.isEmpty || _userId == '0') {
    _showMessage('Please log in again.');
    return;
  }

  if (_effectiveness == null) {
    _showMessage('Please select effectiveness.');
    return;
  }

  final entity = AddDsiEntity(
    userId: _userId,
    date: DateFormat('dd/MM/yyyy').format(_date),
    effectiveness: _effectiveness!,
    description: _descriptionCtrl.text.trim(),
    saveTime: _saveTimeCtrl.text.trim(),
    saveMoney: _saveMoneyCtrl.text.trim(),
    photoPath: _photoPath,
  );

  bloc.add(SubmitDsiEvent(entity));
}



  // =====================================================
  // INPUT
  // =====================================================

  Widget _numericInput({
    required String title,
    required TextEditingController controller,
    required IconData icon,
    required int maxLength,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(maxLength),
      ],
      style: TextStyle(fontSize: 13, color: context.primaryTextColor),
      decoration: InputDecoration(
        labelText: title,
        prefixIcon: Icon(icon, size: 19, color: context.primaryColor),
        isDense: true,
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return null;
        }

        if (int.tryParse(value) == null) {
          return 'Invalid value';
        }

        return null;
      },
    );
  }

  // =====================================================
  // PHOTO PREVIEW
  // =====================================================

  Widget _imagePickerCard() {
    return InkWell(
     // onTap: _pickingImage ? null : _pickImage,

    onTap: _pickingImage || _voiceActive
    ? null
    : _pickImage,

      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: context.cardBackgroundColor,
          border: Border.all(color: context.borderColor),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Container(
                width: 76,
                height: 72,
                color: context.primaryColor.withValues(alpha: .10),
                child: _photoPath == null
                    ? Icon(
                        Icons.add_photo_alternate_outlined,
                        color: context.primaryColor,
                        size: 30,
                      )
                    : Image.file(
                        File(_photoPath!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.broken_image),
                      ),
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _photoPath == null ? 'Add  Photo' : 'Photo Selected',
                    style: TextStyle(
                      color: context.primaryTextColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _photoPath == null
                        ? 'Camera or Gallery (Optional)'
                        : 'Tap to change the photo',
                    style: TextStyle(
                      color: context.secondaryTextColor,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),

            if (_photoPath != null)
              IconButton(
                tooltip: 'Remove photo',
                onPressed: () {
                  setState(() {
                    _photoPath = null;
                  });
                },
                icon: Icon(
                  Icons.delete_outline,
                  color: context.appColors.error,
                ),
              )
            else
              Icon(Icons.add_circle_outline, color: context.primaryColor),
          ],
        ),
      ),
    );
  }

// =====================================================
// DESCRIPTION WITH VOICE TO TEXT
// =====================================================

  Widget _descriptionInput() {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // ==========================================
      // DESCRIPTION HEADER WITH LANGUAGE DROPDOWN
      // ==========================================

      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Expanded(
            child: DsiSectionHeader(
              title: 'Description *',
              subtitle: 'Explain the improvement or outcome',
              icon: Icons.description_outlined,
            ),
          ),

          const SizedBox(width: 8),

          // LANGUAGE DROPDOWN
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: context.primaryColor.withValues(
                alpha: 0.06,
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: context.primaryColor.withValues(
                  alpha: 0.25,
                ),
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedLanguage,

                isDense: true,

                dropdownColor: context.cardBackgroundColor,

                borderRadius: BorderRadius.circular(12),

                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: context.primaryColor,
                ),

                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.primaryTextColor,
                ),

                items: _languages.entries.map((entry) {
                  return DropdownMenuItem<String>(
                    value: entry.key,
                    child: Text(entry.value),
                  );
                }).toList(),

                onChanged: _voiceActive
                    ? null
                    : (value) {
                        if (value != null) {
                          _changeLanguage(value);
                        }
                      },
              ),
            ),
          ),
        ],
      ),

      const SizedBox(height: 8),

      // ==========================================
      // DESCRIPTION TEXT FIELD
      // ==========================================

      TextFormField(
        controller: _descriptionCtrl,

        minLines: 4,
        maxLines: 6,
        maxLength: _descriptionLimit,

        readOnly: _voiceActive,

        keyboardType: TextInputType.multiline,

        textCapitalization: TextCapitalization.sentences,

        textAlignVertical: TextAlignVertical.top,

        style: TextStyle(
          fontSize: 13,
          color: context.primaryTextColor,
        ),

        decoration: InputDecoration(
          hintText:
              'Describe the DSI activity, benefits and results...',

          hintStyle: TextStyle(
            fontSize: 12,
            color: context.secondaryTextColor,
          ),

          alignLabelWithHint: true,

          isDense: true,

          // ======================================
          // MICROPHONE BUTTON - AUTO STOP
          // ======================================

          suffixIcon: Padding(
            padding: const EdgeInsets.all(7),

            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(
                    milliseconds: 250,
                  ),

                  decoration: BoxDecoration(
                    shape: BoxShape.circle,

                    color: _isListening
                        ? Colors.red.withValues(alpha: 0.12)
                        : context.primaryColor.withValues(
                            alpha: 0.10,
                          ),

                    boxShadow: _isListening
                        ? [
                            BoxShadow(
                              color: Colors.red.withValues(
                                alpha: 0.25,
                              ),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ]
                        : [],
                  ),

                  child: IconButton(
                    tooltip: _isListening
                        ? 'Listening...'
                        : 'Start voice typing',

                    // Only start voice recognition.
                    // No manual stop functionality.
                    onPressed: _voiceActive
                        ? null
                        : _startListening,

                    icon: _speechBusy
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.primaryColor,
                            ),
                          )
                        : Icon(
                            Icons.mic_rounded,

                            color: _isListening
                                ? Colors.red
                                : context.primaryColor,

                            size: 23,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),

        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Please enter DSI description';
          }

          return null;
        },
      ),

      // ==========================================
      // LISTENING STATUS - WITHOUT STOP BUTTON
      // ==========================================

      if (_isListening)
        Container(
          width: double.infinity,

          margin: const EdgeInsets.only(bottom: 10),

          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),

          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.06),

            borderRadius: BorderRadius.circular(10),

            border: Border.all(
              color: Colors.red.withValues(alpha: 0.20),
            ),
          ),

          child: Row(
            children: [
              const SizedBox(
                width: 15,
                height: 15,
                child: CircularProgressIndicator(
                  color: Colors.red,
                  strokeWidth: 2,
                ),
              ),

              const SizedBox(width: 9),

              Expanded(
                child: Text(
                  _selectedLanguage == 'mr_IN'
                      ? 'ऐकत आहे... कृपया बोला'
                      : _selectedLanguage == 'hi_IN'
                          ? 'सुन रहा है... कृपया बोलिए'
                          : 'Listening... Please speak',

                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              // Manual Stop button removed.
            ],
          ),
        ),

      const SizedBox(height: 5),
    ],
  );
}


// =====================================================


  // =====================================================
  // MAIN BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DsiBloc, DsiState>(
      listenWhen: (previous, current) =>
          previous.success != current.success ||
          previous.error != current.error,

      listener: (context, state) {
        if (state.success != null) {
          _showMessage(state.success!);

          // Notify the DSI list to refresh.
          Navigator.of(context).pop(true);
        }

        if (state.error != null) {
          _showMessage(state.error!);
          context.read<DsiBloc>().add(const ClearDsiMessage());
        }
      },

      builder: (context, state) {
        return Scaffold(
          backgroundColor: context.backgroundColor,

          // APP BAR
          appBar: CustomAppBar(
            backgroundColor: context.primaryColor,
            titleStyle: AppTextStyles.appBarTitle.copyWith(
              color: context.onPrimaryColor,
            ),
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 20,
                color: context.onPrimaryColor,
              ),
              onPressed: () => context.go(AppRouter.home),
            ),
            title: 'Add DSI',
            showBackButton: true,
            onBackTap: () => context.go(AppRouter.home),
          ),

          body: AbsorbPointer(
            absorbing: state.submitting,
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                children: [
                  // HEADER

                  
                  // DATE
                  InkWell(
                    onTap: _selectDate,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: context.cardBackgroundColor,
                        border: Border.all(color: context.borderColor),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_month_outlined,
                            color: context.primaryColor,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'DSI Date *',
                                  style: TextStyle(
                                    color: context.secondaryTextColor,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  DateFormat('dd/MM/yyyy').format(_date),
                                  style: TextStyle(
                                    color: context.primaryTextColor,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            color: context.primaryColor,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 11),

                  DropdownButtonFormField<String>(
                    dropdownColor: context.cardBackgroundColor,
                    style: TextStyle(color: context.cardTextColor),
                    iconEnabledColor: context.primaryColor,
                    isExpanded: true,
                    value: _effectiveness,
                    decoration: InputDecoration(
                      labelText: 'Effectiveness *',
                      prefixIcon: Icon(
                        Icons.tune_outlined,
                        color: context.primaryColor,
                      ),
                    ),
                    items: DsiEffectiveness.addOptions
                        .map(
                          (option) => DropdownMenuItem(
                            value: option,
                            child: Text(
                              option,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _effectiveness = value;
                      });
                    },
                    validator: (value) =>
                        value == null ? 'Please select effectiveness' : null,
                  ),

                  const DsiSectionHeader(
                    title: 'Measured Impact',
                    subtitle: 'How much time or money was saved?',
                    icon: Icons.trending_up_outlined,
                  ),

                  // TWO COLUMN LAYOUT
                  Row(
                    children: [
                      Expanded(
                        child: _numericInput(
                          title: 'Save Time (Min)',
                          controller: _saveTimeCtrl,
                          icon: Icons.timer_outlined,
                          maxLength: 5,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: _numericInput(
                          title: 'Save Money (₹)',
                          controller: _saveMoneyCtrl,
                          icon: Icons.currency_rupee,
                          maxLength: 8,
                        ),
                      ),
                    ],
                  ),

                  // const DsiSectionHeader(
                  //   title: 'Description *',
                  //   subtitle: 'Explain the improvement or outcome',
                  //   icon: Icons.description_outlined,
                  // ),

                  // TextFormField(
                  //   controller: _descriptionCtrl,
                  //   minLines: 4,
                  //   maxLines: 6,
                  //   maxLength: 1000,
                  //   decoration: const InputDecoration(
                  //     hintText:
                  //         'Describe the DSI activity, benefits and results...',
                  //     alignLabelWithHint: true,
                  //     isDense: true,
                  //   ),
                  //   validator: (value) {
                  //     if (value == null || value.trim().isEmpty) {
                  //       return 'Please enter DSI description';
                  //     }
                  //     return null;
                  //   },
                  // ),


                  // NEW DESCRIPTION WITH VOICE TYPING
                  _descriptionInput(),

                  // EXISTING IMAGE PICKER
                  _imagePickerCard(),
                
                
                ],
              ),
            ),
          ),

          // FIXED SUBMIT BUTTON
          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
              decoration: BoxDecoration(
                color: context.cardBackgroundColor,
                border: Border(top: BorderSide(color: context.borderColor)),
              ),
              child: SizedBox(
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: context.primaryColor,
                    foregroundColor: context.onPrimaryColor,
                  ),
                 // onPressed: state.submitting || _pickingImage ? null : _submit,

                  onPressed: state.submitting ||_pickingImage || _voiceActive ? null : _submit,


                  icon: state.submitting
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: context.onPrimaryColor,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    state.submitting ? 'Submitting DSI...' : 'Submit DSI',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
