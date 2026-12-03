import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:solufine/core/router/app_router.dart';

import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'package:solufine/core/theme/app_theme_context.dart';
import 'package:solufine/core/theme/typography/app_text_styles.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';
import 'package:solufine/core/utility/widgets/custom_textformfield.dart';

import '../../domain/entities/consultant_doctor.dart';
import '../bloc/consultant_bloc.dart';
import '../bloc/location_cubit.dart';


import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:characters/characters.dart';
import 'dart:async';


class ConsultantFormPage extends StatefulWidget {
  final ConsultantDoctor? consultant;
  final String userId;

  const ConsultantFormPage({super.key, this.consultant, required this.userId});

  @override
  State<ConsultantFormPage> createState() => _ConsultantFormPageState();
}

class _ConsultantFormPageState extends State<ConsultantFormPage> {
  final _formKey = GlobalKey<FormState>();
  bool _submitted = false;

  // Initialize immediately to avoid LateInitializationError.
  final _doctorController = TextEditingController();
  final _ownerController = TextEditingController();
  final _mobileController = TextEditingController();
  final _addressController = TextEditingController();
  final _remarkController = TextEditingController();

  final _doctorFocus = FocusNode();
  final _ownerFocus = FocusNode();
  final _mobileFocus = FocusNode();
  final _addressFocus = FocusNode();
  final _remarkFocus = FocusNode();

  bool get isEdit => widget.consultant != null;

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

//bool get _voiceActive =>_isListening || _speechBusy || _speech.isListening;
bool get _voiceActive =>
    _isListening ||
    _speechBusy ||
    _isStoppingSpeech ||
    _speech.isListening;

 //=====================================================

  @override
  void initState() {
    super.initState();

    final item = widget.consultant;

    if (item != null) {
      _doctorController.text = item.doctorName;
      _ownerController.text = item.ownerName;
      _mobileController.text = item.mobile;
      _addressController.text = item.address;
    }

    context.read<LocationCubit>().initialize(
      userId: widget.userId,
      stateId: item?.stateId,
      districtId: item?.districtId,
      talukaId: item?.talukaId,
    );
  }

  // @override
  // void dispose() {
  //   _doctorController.dispose();
  //   _ownerController.dispose();
  //   _mobileController.dispose();
  //   _addressController.dispose();
  //   _remarkController.dispose();

  //   _doctorFocus.dispose();
  //   _ownerFocus.dispose();
  //   _mobileFocus.dispose();
  //   _addressFocus.dispose();
  //   _remarkFocus.dispose();

  //   super.dispose();
  // }



   @override
  void dispose() {
   _doctorController.dispose();
    _ownerController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    _remarkController.dispose();

    _doctorFocus.dispose();
    _ownerFocus.dispose();
    _mobileFocus.dispose();
    _addressFocus.dispose();
    _remarkFocus.dispose();

    // For speech to text .
        _disposed = true;
      _voiceSession++;
      // Cancel silence timer.
      _silenceTimer?.cancel();
      // Stop microphone.
      _speech.cancel();

        super.dispose();
      }


  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,

        margin: const EdgeInsets.all(16),

        duration: const Duration(seconds: 2),

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),

        content: Text(message, style: AppTextStyles.body),
      ),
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
  _silenceTimer?.cancel();

  debugPrint(
    'SPEECH ERROR: ${error.errorMsg}',
  );

  if (!mounted || _disposed) return;

  setState(() {
    _isListening = false;
    _hasSpoken = false;
  });

  // Keep your existing switch error handling.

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

Future<void> _startListening() async {
 // if (_voiceActive || _disposed) return;

if (!mounted ||
    _disposed ||
    _voiceActive ||
    context.read<ConsultantBloc>().state.status ==
        ConsultantStatus.saving) {
  return;
}

  if (_remarkController.text.characters.length >=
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
        _remarkController.text.trim();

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
        _remarkController.value = TextEditingValue(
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

void _changeLanguage(String language) {
  if (_voiceActive || _disposed) return;

  if (_selectedLanguage == language) return;

  _silenceTimer?.cancel();

  setState(() {
    _selectedLanguage = language;

    _voiceSession++;

    _remarkController.clear();

    _previousDescription = '';
    _lastRecognizedWords = '';
    _hasSpoken = false;
  });

  debugPrint('VOICE LANGUAGE CHANGED: $_selectedLanguage');
}


// ============================================================
// REMARK WITH SPEECH TO TEXT
// ============================================================

 // ============================================================
// REMARK WITH SPEECH TO TEXT
// ============================================================

Widget _buildRemarkCard() {
  return BlocBuilder<ConsultantBloc, ConsultantState>(
    buildWhen: (previous, current) =>
        previous.status != current.status,

    builder: (context, state) {
      // ======================================================
      // DISABLE CONDITIONS
      // ======================================================

      final bool disabled =
          _voiceActive ||
          state.status == ConsultantStatus.saving;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          // ==================================================
          // REMARK HEADER WITH LANGUAGE DROPDOWN
          // ==================================================

          Row(
            crossAxisAlignment: CrossAxisAlignment.center,

            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.notes_rounded,
                      size: 19.sp,
                      color: context.appPrimary,
                    ),

                    SizedBox(width: 7.w),

                    Expanded(
                      child: Text(
                        'Remark',

                        style: AppTextStyles.inputLabel.copyWith(
                          color: context.appOnCard,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(width: 8.w),

              // ==============================================
              // LANGUAGE DROPDOWN
              // ==============================================

              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 10.w,
                  vertical: 2.h,
                ),

                decoration: BoxDecoration(
                  color: context.appPrimary.withValues(
                    alpha: 0.06,
                  ),

                  borderRadius: BorderRadius.circular(10.r),

                  border: Border.all(
                    color: context.appPrimary.withValues(
                      alpha: 0.25,
                    ),
                  ),
                ),

                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedLanguage,

                    isDense: true,

                    dropdownColor: context.appCard,

                    borderRadius: BorderRadius.circular(12.r),

                    icon: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18.sp,
                      color: context.appPrimary,
                    ),

                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: context.appOnCard,
                    ),

                    items: _languages.entries.map((entry) {
                      return DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      );
                    }).toList(),

                    // UPDATED CONDITION
                    onChanged: disabled
                        ? null
                        : (String? value) {
                            if (value != null) {
                              _changeLanguage(value);
                            }
                          },
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 10.h),

          // ==================================================
          // REMARK TEXT FIELD
          // ==================================================

          TextField(
            controller: _remarkController,

            focusNode: _remarkFocus,

            minLines: 3,

            maxLines: 5,

            maxLength: _descriptionLimit,

            // UPDATED CONDITION
            readOnly: disabled,

            keyboardType: TextInputType.multiline,

            textInputAction: TextInputAction.newline,

            textCapitalization:
                TextCapitalization.sentences,

            textAlignVertical: TextAlignVertical.top,

            style: AppTextStyles.input.copyWith(
              color: context.appOnCard,
            ),

            decoration: InputDecoration(
              hintText: 'Enter Remark',

              hintStyle: AppTextStyles.inputHint.copyWith(
                color: context.appSubText,
              ),

              filled: true,

              fillColor: context.appInputBackground,

              // ==============================================
              // REMARK PREFIX ICON
              // ==============================================

              prefixIcon: Padding(
                padding: EdgeInsets.only(bottom: 35.h),

                child: Icon(
                  Icons.edit_note_rounded,
                  size: 21.sp,
                  color: context.appPrimary,
                ),
              ),

              contentPadding: EdgeInsets.all(13.w),

              // ==============================================
              // TEXT FIELD BORDER
              // ==============================================

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13.r),

                borderSide: BorderSide(
                  color: context.appBorder,
                ),
              ),

              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13.r),

                borderSide: BorderSide(
                  color: _isListening
                      ? context.appPrimary
                      : context.appBorder,
                ),
              ),

              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13.r),

                borderSide: BorderSide(
                  color: context.appPrimary,
                  width: 1.2,
                ),
              ),

              // ==============================================
              // MICROPHONE BUTTON - AUTOMATIC STOP
              // ==============================================

              suffixIcon: Padding(
                padding: EdgeInsets.all(7.w),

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
                            ? Colors.red.withValues(
                                alpha: 0.12,
                              )
                            : context.appPrimary.withValues(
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

                        // UPDATED CONDITION
                        // Automatically stop when speaking ends.

                        onPressed: disabled
                            ? null
                            : _startListening,

                        icon: _speechBusy
                            ? SizedBox(
                                width: 20.w,

                                height: 20.w,

                                child: CircularProgressIndicator(
                                  strokeWidth: 2,

                                  color: context.appPrimary,
                                ),
                              )
                            : Icon(
                                Icons.mic_rounded,

                                color: _isListening
                                    ? Colors.red
                                    : context.appPrimary,

                                size: 23.sp,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ==================================================
          // LISTENING STATUS - AUTOMATIC STOP
          // ==================================================

          if (_isListening)
            Container(
              width: double.infinity,

              margin: EdgeInsets.only(bottom: 5.h),

              padding: EdgeInsets.symmetric(
                horizontal: 12.w,
                vertical: 10.h,
              ),

              decoration: BoxDecoration(
                color: Colors.red.withValues(
                  alpha: 0.06,
                ),

                borderRadius: BorderRadius.circular(10.r),

                border: Border.all(
                  color: Colors.red.withValues(
                    alpha: 0.20,
                  ),
                ),
              ),

              child: Row(
                children: [
                  SizedBox(
                    width: 15.w,

                    height: 15.w,

                    child: const CircularProgressIndicator(
                      color: Colors.red,

                      strokeWidth: 2,
                    ),
                  ),

                  SizedBox(width: 9.w),

                  Expanded(
                    child: Text(
                      _selectedLanguage == 'mr_IN'
                          ? 'ऐकत आहे... कृपया बोला'
                          : _selectedLanguage == 'hi_IN'
                              ? 'सुन रहा है... कृपया बोलिए'
                              : 'Listening... Please speak',

                      style: TextStyle(
                        color: Colors.red,

                        fontSize: 12.sp,

                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ); // Column
    }, // BlocBuilder builder
  ); // BlocBuilder
}

// =====================================================


  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter $label';
    }
    return null;
  }

  String? _validateMobile(String? value) {
    final mobile = value?.trim() ?? '';
    if (!RegExp(r'^\d{10}$').hasMatch(mobile)) {
      return 'Enter a valid 10-digit mobile number';
    }
    return null;
  }

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      isDense: true,
      filled: true,
      fillColor: context.appInputBackground,
      prefixIcon: Icon(icon, size: 20, color: context.appPrimary),
      labelStyle: TextStyle(color: context.appSubText, fontSize: 13),
      floatingLabelStyle: TextStyle(color: context.appPrimary, fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      counterText: '',
      border: _border(context.appBorder),
      enabledBorder: _border(context.appBorder),
      focusedBorder: _border(context.appPrimary, width: 1.5),
      disabledBorder: _border(context.appBorder),
      errorBorder: _border(context.appError),
      focusedErrorBorder: _border(context.appError, width: 1.5),
    );
  }

  Widget _section({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 32,
                width: 32,
                decoration: BoxDecoration(
                  color: context.appPrimary.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: context.appPrimary, size: 17),
              ),
              const SizedBox(width: 9),
              Text(
                title,
                style: TextStyle(
                  color: context.appText,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _basicDetails() {
    return _section(
      title: 'Doctor Information',
      icon: Icons.medical_services_outlined,
      child: Column(
        children: [
          CustomTextFormField(
            controller: _doctorController,
            focusNode: _doctorFocus,
            labelText: 'Doctor Name *',
            hintText: 'Enter doctor name',
            prefixIcon: Icons.medical_services_outlined,
            textInputAction: TextInputAction.next,
            showKeyboardDone: false,
            onFieldSubmitted: (_) {
              _ownerFocus.requestFocus();
            },
            validator: (value) => _required(value, 'doctor name'),
          ),

          const SizedBox(height: 10),

          CustomTextFormField(
            controller: _ownerController,
            focusNode: _ownerFocus,
            labelText: 'Owner Name *',
            hintText: 'Enter owner name',
            prefixIcon: Icons.person_outline,
            textInputAction: TextInputAction.next,
            showKeyboardDone: false,
            onFieldSubmitted: (_) {
              _mobileFocus.requestFocus();
            },
            validator: (value) => _required(value, 'owner name'),
          ),

          const SizedBox(height: 10),

          // Mobile uses standard TextFormField so no
          // change to CustomTextFormField is required.
          TextFormField(
            controller: _mobileController,
            focusNode: _mobileFocus,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: TextStyle(color: context.appInputText, fontSize: 14),
            decoration: _decoration(
              'Mobile Number *',
              Icons.phone_android_outlined,
            ),
            validator: _validateMobile,
            onFieldSubmitted: (_) {
              _addressFocus.requestFocus();
            },
          ),
        ],
      ),
    );
  }

  Widget _addressDetails() {
    return _section(
      title: 'Address and Remark',
      icon: Icons.home_outlined,
      child: Column(
        children: [
          CustomTextFormField(
            controller: _addressController,
            focusNode: _addressFocus,
            labelText: 'Address *',
            hintText: 'Enter address',
            prefixIcon: Icons.location_on_outlined,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            maxLines: 2,
            showKeyboardDone: true,
            validator: (value) => _required(value, 'address'),
          ),

          const SizedBox(height: 10),

          // CustomTextFormField(
          //   controller: _remarkController,
          //   focusNode: _remarkFocus,
          //   labelText: 'Remark',
          //   hintText: 'Enter remark',
          //   prefixIcon: Icons.notes_outlined,
          //   keyboardType: TextInputType.multiline,
          //   textInputAction: TextInputAction.newline,
          //   maxLines: 2,
          //   showKeyboardDone: true,
          // ),

          _buildRemarkCard()
        ],
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String? selected,
    required Map<String, String> items,
    required IconData icon,
    required bool enabled,
    required ValueChanged<String?> onChanged,
    required String keyName,
  }) {
    final value =
        selected != null && selected != '0' && items.containsKey(selected)
        ? selected
        : null;

    return DropdownButtonFormField<String>(
      key: ValueKey('$keyName-$value'),
      initialValue: value,
      autovalidateMode: _submitted
          ? AutovalidateMode.always
          : AutovalidateMode.disabled,
      isExpanded: true,
      dropdownColor: context.appCard,
      style: TextStyle(color: context.appInputText, fontSize: 13),
      icon: Icon(Icons.keyboard_arrow_down_rounded, color: context.appPrimary),
      decoration: _decoration(label, icon),
      items: items.entries
          .where((entry) => entry.key != '0')
          .map(
            (entry) => DropdownMenuItem<String>(
              value: entry.key,
              child: Text(
                entry.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: enabled ? onChanged : null,
      validator: (_) {
        // Validate the current Cubit selection rather
        // than a stale FormField value.
        final location = context.read<LocationCubit>().state;
        final currentId = keyName == 'state'
            ? location.stateId
            : keyName.startsWith('district')
            ? location.districtId
            : location.talukaId;

        if (currentId == null ||
            currentId.isEmpty ||
            currentId == '0' ||
            !items.containsKey(currentId)) {
          return 'Please select $label';
        }
        return null;
      },
    );
  }

  Widget _locationDetails() {
    return BlocBuilder<LocationCubit, LocationState>(
      builder: (context, location) {
        final cubit = context.read<LocationCubit>();

        final states = {
          for (final item in location.states)
            if (item.id != '0') item.id: item.name,
        };

        final districts = {
          for (final item in location.districts)
            if (item.id != '0') item.id: item.name,
        };

        final talukas = {
          for (final item in location.talukas)
            if (item.id != '0') item.id: item.name,
        };

        return _section(
          title: 'Location Details',
          icon: Icons.map_outlined,
          child: Column(
            children: [
              if (location.statesLoading) ...[
                LinearProgressIndicator(
                  color: context.appPrimary,
                  minHeight: 2,
                ),
                const SizedBox(height: 8),
              ],

              _dropdown(
                label: 'State *',
                selected: location.stateId,
                items: states,
                icon: Icons.map_outlined,
                enabled: !location.statesLoading && states.isNotEmpty,
                onChanged: cubit.changeState,
                keyName: 'state',
              ),

              const SizedBox(height: 10),

              if (location.districtsLoading) ...[
                LinearProgressIndicator(
                  color: context.appPrimary,
                  minHeight: 2,
                ),
                const SizedBox(height: 8),
              ],

              _dropdown(
                label: 'District *',
                selected: location.districtId,
                items: districts,
                icon: Icons.location_city_outlined,
                enabled:
                    location.stateId != null &&
                    !location.districtsLoading &&
                    districts.isNotEmpty,
                onChanged: cubit.changeDistrict,
                keyName: 'district-${location.stateId}',
              ),

              const SizedBox(height: 10),

              _dropdown(
                label: 'Taluka *',
                selected: location.talukaId,
                items: talukas,
                icon: Icons.place_outlined,
                enabled:
                    location.districtId != null &&
                    !location.districtsLoading &&
                    talukas.isNotEmpty,
                onChanged: cubit.changeTaluka,
                keyName:
                    'taluka-${location.stateId}-'
                    '${location.districtId}',
              ),

              if (location.error.isNotEmpty) ...[
                const SizedBox(height: 9),
                Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 17,
                      color: context.appError,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        location.error,
                        style: TextStyle(color: context.appError, fontSize: 11),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        cubit.initialize(
                          userId: widget.userId,
                          stateId: location.stateId,
                          districtId: location.districtId,
                          talukaId: location.talukaId,
                        );
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _saveConsultant() {
    final bloc = context.read<ConsultantBloc>();

    if (bloc.state.status == ConsultantStatus.saving) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _submitted = true);

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final location = context.read<LocationCubit>().state;

    final state = location.selectedState;
    final district = location.selectedDistrict;
    final taluka = location.selectedTaluka;

    if (location.statesLoading ||
        location.districtsLoading ||
        state == null ||
        district == null ||
        taluka == null ||
        state.id == '0' ||
        district.id == '0' ||
        taluka.id == '0') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please select State, District and Taluka.',
            style: TextStyle(color: context.appColors.onError),
          ),
          backgroundColor: context.appError,
        ),
      );
      return;
    }

    if (widget.userId.trim().isEmpty || widget.userId.trim() == '0') {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Employee ID is required.')));
      return;
    }

    if (isEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Update Doctor API is required for editing.'),
        ),
      );
      return;
    }

    final consultant = ConsultantDoctor(
      id: 'CD${DateTime.now().microsecondsSinceEpoch}',
      doctorName: _doctorController.text.trim(),
      ownerName: _ownerController.text.trim(),
      mobile: _mobileController.text.trim(),
      address: _addressController.text.trim(),
      stateId: state.id,
      stateName: state.name,
      districtId: district.id,
      districtName: district.name,
      talukaId: taluka.id,
      talukaName: taluka.name,
      createdAt: DateTime.now(),
    );

    bloc.add(
      AddDoctor(
        userId: widget.userId.trim(),
        consultant: consultant,
        remark: _remarkController.text.trim(),
      ),
    );
  }

  Widget _bottomButton() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 9, 14, 11),
        decoration: BoxDecoration(
          color: context.appCard,
          border: Border(top: BorderSide(color: context.appBorder)),
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: BlocBuilder<ConsultantBloc, ConsultantState>(
              builder: (context, state) {
                final saving = state.status == ConsultantStatus.saving;

                return SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: saving ? null : _saveConsultant,
                    icon: saving
                        ? SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.appOnPrimary.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          )
                        : Icon(
                            isEdit ? Icons.edit_outlined : Icons.save_outlined,
                          ),
                    label: Text(
                      saving
                          ? 'Saving...'
                          : isEdit
                          ? 'Update Consultant'
                          : 'Save Consultant',
                    ),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ConsultantBloc, ConsultantState>(
      listenWhen: (previous, current) =>
          previous.status == ConsultantStatus.saving &&
          (current.status == ConsultantStatus.saved ||
              current.status == ConsultantStatus.failure),
      listener: (context, state) {
        if (state.status == ConsultantStatus.saved) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.message.isNotEmpty
                    ? state.message
                    : 'Doctor added successfully.',
              ),
              backgroundColor: context.appPrimary,
            ),
          );
          context.pop(true);
        } else if (state.status == ConsultantStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.message,
                style: TextStyle(color: context.appColors.onError),
              ),
              backgroundColor: context.appError,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: context.backgroundColor,
        resizeToAvoidBottomInset: true,

        appBar: CustomAppBar(
          // leading: IconButton(
          //   icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          //   onPressed: () => Navigator.pop(context),
          // ),
          title: 'Add Consultant Doctor',
          showBackButton: true,
          onBackTap: () => Navigator.pop(context),
          actionIcon: Icons.refresh_rounded,
          // onActionIconTap: _fetchActivities,
        ),

        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 650),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                child: Form(
                  key: _formKey,
                  autovalidateMode: _submitted
                      ? AutovalidateMode.always
                      : AutovalidateMode.disabled,
                  child: Column(
                    children: [
                      _basicDetails(),
                      const SizedBox(height: 11),
                      _locationDetails(),
                      const SizedBox(height: 11),
                      _addressDetails(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: _bottomButton(),
      ),
    );
  }
}
