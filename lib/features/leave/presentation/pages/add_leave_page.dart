import 'package:solufine/core/theme/typography/app_text_styles.dart';
import 'package:solufine/core/di/leave_list_di.dart';
import 'package:solufine/core/router/app_router.dart';
import 'package:solufine/core/theme/app_theme_context.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';
import 'package:solufine/core/utility/widgets/custom_textformfield.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../bloc/leave_bloc.dart';
import '../bloc/leave_event.dart';
import '../bloc/leave_state.dart';

import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:characters/characters.dart';
import 'dart:async';

class AddLeavePage extends StatefulWidget {
  const AddLeavePage({super.key});

  @override
  State<AddLeavePage> createState() => _AddLeavePageState();
}

class _AddLeavePageState extends State<AddLeavePage> {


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

// bool get _voiceActive =>
//     _isListening || _speechBusy || _speech.isListening;

    bool get _voiceActive =>
    _isListening ||
    _speechBusy ||
    _isStoppingSpeech ||
    _speech.isListening;

 //=====================================================   


  // ============================================================
  // COLORS
  // ============================================================

  Color get primaryGreen => context.primaryColor;
  Color get darkGreen => context.primaryColor;
  Color get lightGreen => context.primaryColor.withValues(alpha: 0.1);
  Color get backgroundColor => context.backgroundColor;

  // ============================================================
  // CONTROLLER
  // ============================================================

  final TextEditingController reasonController = TextEditingController();

  // ============================================================
  // VARIABLES
  // ============================================================

  DateTime? fromDate;
  DateTime? toDate;

  String startLeaveType = "Full Day";
  String endLeaveType = "Full Day";

  late LeaveBloc leaveBloc;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    leaveBloc = sl<LeaveBloc>();
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  // @override
  // void dispose() {
  //   reasonController.dispose();
  //   leaveBloc.close();

  //   super.dispose();
  // }

 @override
void dispose() {
  // Prevent delayed speech callbacks.
  _disposed = true;

  _voiceSession++;

  // Cancel silence detection timer.
  _silenceTimer?.cancel();

  // Stop microphone.
  _speech.cancel();

  // Dispose text controller.
  reasonController.dispose();

  // Close BLoC.
  leaveBloc.close();

  super.dispose();
}

void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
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


      // onError: (error) {
      //   debugPrint(
      //     'SPEECH ERROR: ${error.errorMsg}',
      //   );

      //   if (!mounted || _disposed) return;

      //   setState(() {
      //     _isListening = false;
      //   });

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
  if (_voiceActive || _disposed) return;

  if (reasonController.text.characters.length >=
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
        reasonController.text.trim();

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
        reasonController.value = TextEditingValue(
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

    reasonController.clear();

    _previousDescription = '';
    _lastRecognizedWords = '';
    _hasSpoken = false;
  });

  debugPrint('VOICE LANGUAGE CHANGED: $_selectedLanguage');
}


// =====================================================






  // ============================================================
  // DATE PICKER - FROM DATE
  // ============================================================

  Future<void> _selectFromDate() async {
    final DateTime today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );

    final selected = await showDatePicker(
      context: context,
      initialDate: fromDate ?? today,
      firstDate: today,
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(colorScheme: context.appColors),
          child: child!,
        );
      },
    );

    if (selected == null) return;

    setState(() {
      fromDate = selected;

      // If current To Date is before new From Date,
      // clear To Date.
      if (toDate != null && toDate!.isBefore(selected)) {
        toDate = null;
      }

      // Reset leave types when changing From Date.
      startLeaveType = "Full Day";
      endLeaveType = "Full Day";

      // If From and To are same date,
      // synchronize End Day.
      if (toDate != null && _isSameDate(fromDate!, toDate!)) {
        endLeaveType = startLeaveType;
      }
    });
  }

  // ============================================================
  // DATE PICKER - TO DATE
  // ============================================================

  Future<void> _selectToDate() async {
    if (fromDate == null) {
      _showError("Please select From Date first");
      return;
    }

    final selected = await showDatePicker(
      context: context,
      initialDate: toDate ?? fromDate!,
      firstDate: fromDate!,
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(colorScheme: context.appColors),
          child: child!,
        );
      },
    );

    if (selected == null) return;

    setState(() {
      toDate = selected;

      // ========================================================
      // SAME DATE
      // ========================================================

      if (_isSameDate(fromDate!, selected)) {
        // Automatically copy Start Day to End Day.
        //
        // Full Day   -> Full Day
        // First Half -> First Half
        // Second Half -> Second Half
        //
        endLeaveType = startLeaveType;
      }
      // ========================================================
      // MULTIPLE DATE
      // ========================================================
      else {
        // For multiple dates, End Day can be selected separately.
        endLeaveType = "Full Day";
      }
    });
  }

  // ============================================================
  // SAME DATE CHECK
  // ============================================================

  bool _isSameDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  // ============================================================
  // DATE DIFFERENCE
  // ============================================================

  int get dateDifference {
    if (fromDate == null || toDate == null) {
      return 0;
    }

    final DateTime from = DateTime(
      fromDate!.year,
      fromDate!.month,
      fromDate!.day,
    );

    final DateTime to = DateTime(toDate!.year, toDate!.month, toDate!.day);

    return to.difference(from).inDays + 1;
  }

  // ============================================================
  // TOTAL LEAVE DAYS
  // ============================================================

  double get totalLeaveDays {
    if (fromDate == null || toDate == null) {
      return 0;
    }

    final int days = dateDifference;

    // ==========================================================
    // SAME DATE
    // ==========================================================

    if (days == 1) {
      switch (startLeaveType) {
        case "First Half":
          return 0.5;

        case "Second Half":
          return 0.5;

        case "Full Day":
        default:
          return 1.0;
      }
    }

    // ==========================================================
    // MULTIPLE DATES
    // ==========================================================

    double total = days.toDouble();

    final bool startIsHalf =
        startLeaveType == "First Half" || startLeaveType == "Second Half";

    final bool endIsHalf =
        endLeaveType == "First Half" || endLeaveType == "Second Half";

    if (startIsHalf) {
      total -= 0.5;
    }

    if (endIsHalf) {
      total -= 0.5;
    }

    return total;
  }

  // ============================================================
  // FORMAT LEAVE DAYS
  // ============================================================

  String _formatLeaveDays(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }

    return value.toStringAsFixed(1);
  }

  void _onStartLeaveTypeChanged(String? value) {
    if (value == null) return;

    setState(() {
      startLeaveType = value;

      if (fromDate != null &&
          toDate != null &&
          _isSameDate(fromDate!, toDate!)) {
        endLeaveType = value;
      }
    });
  }

  void _onEndLeaveTypeChanged(String? value) {
    if (value == null) return;

    setState(() {
      endLeaveType = value;
    });
  }

  // ============================================================
  // SUBMIT
  // ============================================================

  void _submit() {


 if (_voiceActive || _disposed) {
    return;
  }
  FocusScope.of(context).unfocus();

    // ----------------------------------------------------------
    // FROM DATE
    // ----------------------------------------------------------

    if (fromDate == null) {
      _showError("Please select From Date");
      return;
    }

    // ----------------------------------------------------------
    // TO DATE
    // ----------------------------------------------------------

    if (toDate == null) {
      _showError("Please select To Date");
      return;
    }

    // ----------------------------------------------------------
    // DATE VALIDATION
    // ----------------------------------------------------------

    if (toDate!.isBefore(fromDate!)) {
      _showError("To Date cannot be before From Date");
      return;
    }

    // ----------------------------------------------------------
    // SAME DATE SYNCHRONIZATION
    // ----------------------------------------------------------

    if (_isSameDate(fromDate!, toDate!)) {
      endLeaveType = startLeaveType;
    }

    // ----------------------------------------------------------
    // REASON
    // ----------------------------------------------------------

    if (reasonController.text.trim().isEmpty) {
      _showError("Please enter reason");
      return;
    }

    // ----------------------------------------------------------
    // TOTAL DAYS
    // ----------------------------------------------------------

    if (totalLeaveDays <= 0) {
      _showError("Invalid leave days");
      return;
    }

    // ----------------------------------------------------------
    // FORMAT DATE
    // ----------------------------------------------------------

    final String formattedFromDate = DateFormat("yyyy-MM-dd").format(fromDate!);

    final String formattedToDate = DateFormat("yyyy-MM-dd").format(toDate!);

    // ----------------------------------------------------------
    // BLOC EVENT
    // ----------------------------------------------------------

    leaveBloc.add(
      AddLeaveEvent(
        fromDate: formattedFromDate,
        endDate: formattedToDate,
        startLeaveType: startLeaveType,
        endLeaveType: endLeaveType,
        totalLeaveDays: totalLeaveDays.toString(),
        reason: reasonController.text.trim(),
      ),
    );
  }

  // ============================================================
  // ERROR MESSAGE
  // ============================================================

  void _showError(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: context.appColors.onError,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message, style: AppTextStyles.body)),
          ],
        ),
        backgroundColor: context.appColors.error,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: leaveBloc,
      child: BlocConsumer<LeaveBloc, LeaveState>(
        listener: (context, state) {
          // ======================================================
          // SUCCESS
          // ======================================================

          if (state.addLeaveStatus == AddLeaveStatus.success) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: context.onPrimaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.successMessage ?? "Leave applied successfully",
                        style: AppTextStyles.body,
                      ),
                    ),
                  ],
                ),
                backgroundColor: primaryGreen,
                behavior: SnackBarBehavior.floating,
                margin: const EdgeInsets.all(12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );

            Future.delayed(const Duration(milliseconds: 500), () {
              if (context.mounted) {
                context.pop(true);
              }
            });
          }

          // ======================================================
          // FAILURE
          // ======================================================

          if (state.addLeaveStatus == AddLeaveStatus.failure) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: context.appColors.onError,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.errorMessage ?? "Unable to apply leave",
                        style: AppTextStyles.body,
                      ),
                    ),
                  ],
                ),
                backgroundColor: context.appColors.error,
                behavior: SnackBarBehavior.floating,
                margin: const EdgeInsets.all(12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }
        },
        builder: (context, state) {
          final bool isLoading = state.addLeaveStatus == AddLeaveStatus.loading;

          final bool sameDate =
              fromDate != null &&
              toDate != null &&
              _isSameDate(fromDate!, toDate!);

          return Scaffold(
            backgroundColor: backgroundColor,

            appBar: CustomAppBar(
              title: 'Apply Leave',

              showBackButton: true,
              onBackTap: () => Navigator.pop(context),

              actionIcon: Icons.arrow_back_ios_new,
              // onActionIconTap: () {
              //   Navigator.pop(context);
              // },
            ),

            // ==================================================
            // BODY
            // ==================================================
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ====================================
                          // DATES
                          // ====================================
                          _sectionTitle(
                            Icons.date_range_rounded,
                            "Leave Dates",
                          ),

                          const SizedBox(height: 7),

                          _buildDateSection(),

                          const SizedBox(height: 13),

                          // ====================================
                          // LEAVE TYPE
                          // ====================================
                          _sectionTitle(Icons.timelapse_rounded, "Leave Type"),

                          const SizedBox(height: 7),

                          _buildLeaveTypeSection(),

                          const SizedBox(height: 13),

                          // ====================================
                          // TOTAL DAYS
                          // ====================================
                          _buildTotalDaysCard(),

                          const SizedBox(height: 13),

                          // ====================================
                          // REASON
                          // ====================================
                          _buildReasonField(),

                          // Small bottom space
                          const SizedBox(height: 5),
                        ],
                      ),
                    ),
                  ),

                  // ==================================================
                  // BOTTOM BUTTONS
                  // ==================================================
                  _buildBottomButtons(isLoading),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 17, color: primaryGreen),
        const SizedBox(width: 6),
        Text(
          title,
          style: AppTextStyles.labelLarge.copyWith(
            color: context.primaryTextColor,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // DATE SECTION
  // ============================================================

  Widget _buildDateSection() {
    return Row(
      children: [
        Expanded(
          child: _dateCard(
            title: "FROM *",
            date: fromDate,
            icon: Icons.login_rounded,
            onTap: _selectFromDate,
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: _dateCard(
            title: "TO *",
            date: toDate,
            icon: Icons.logout_rounded,
            onTap: _selectToDate,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // DATE CARD
  // ============================================================

  Widget _dateCard({
    required String title,
    required DateTime? date,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final bool selected = date != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: context.cardBackgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? primaryGreen.withValues(alpha: 0.35)
                : context.borderColor,
          ),
        ),
        child: Row(
          children: [
            Container(
              height: 32,
              width: 32,
              decoration: BoxDecoration(
                color: selected ? lightGreen : context.appTheme.inputBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 16,
                color: selected ? primaryGreen : context.secondaryTextColor,
              ),
            ),

            const SizedBox(width: 8),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.badge.copyWith(
                      letterSpacing: 0.6,
                      color: context.secondaryTextColor,
                    ),
                  ),

                  const SizedBox(height: 2),

                  Text(
                    date == null
                        ? "Select date"
                        : DateFormat("dd MMM yyyy").format(date),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.buttonSmall.copyWith(
                      color: date == null
                          ? context.secondaryTextColor
                          : context.cardTextColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // LEAVE TYPE SECTION
  // ============================================================

  Widget _buildLeaveTypeSection() {
    final bool sameDate =
        fromDate != null && toDate != null && _isSameDate(fromDate!, toDate!);

    return Row(
      children: [
        Expanded(
          child: _leaveTypeDropdown(
            label: "START DAY *",
            value: startLeaveType,
            enabled: true,
            onChanged: _onStartLeaveTypeChanged,
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: _leaveTypeDropdown(
            label: "END DAY *",
            value: endLeaveType,
            // Disable End Day for same date.
            enabled: !sameDate,
            onChanged: _onEndLeaveTypeChanged,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // LEAVE TYPE DROPDOWN
  // ============================================================

  Widget _leaveTypeDropdown({
    required String label,
    required String value,
    required bool enabled,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: 62,
      padding: const EdgeInsets.fromLTRB(11, 6, 6, 2),
      decoration: BoxDecoration(
        color: enabled
            ? context.cardBackgroundColor
            : context.appTheme.inputBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.badge.copyWith(
              letterSpacing: 0.6,
              color: context.secondaryTextColor,
            ),
          ),

          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                isDense: true,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: enabled ? primaryGreen : context.secondaryTextColor,
                ),
                style: AppTextStyles.buttonSmall.copyWith(
                  color: enabled
                      ? context.cardTextColor
                      : context.secondaryTextColor,
                ),
                onChanged: enabled ? onChanged : null,
                items: [
                  DropdownMenuItem(
                    value: "Full Day",
                    child: Text("Full Day", style: AppTextStyles.input),
                  ),
                  DropdownMenuItem(
                    value: "First Half",
                    child: Text("First Half", style: AppTextStyles.input),
                  ),
                  DropdownMenuItem(
                    value: "Second Half",
                    child: Text("Second Half", style: AppTextStyles.input),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TOTAL DAYS CARD
  // ============================================================

  Widget _buildTotalDaysCard() {
    final bool hasDates = fromDate != null && toDate != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: primaryGreen.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: primaryGreen,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              Icons.calendar_month_rounded,
              color: context.onPrimaryColor,
              size: 19,
            ),
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "TOTAL LEAVE DAYS",
                  style: AppTextStyles.badge.copyWith(
                    letterSpacing: 0.6,
                    color: primaryGreen,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  "Calculated automatically",
                  style: AppTextStyles.helperText.copyWith(
                    color: context.secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),

          Text(
            hasDates ? _formatLeaveDays(totalLeaveDays) : "0",
            style: AppTextStyles.pageTitle.copyWith(color: primaryGreen),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // REASON FIELD
  // ============================================================

  // Widget _buildReasonField() {
  //   return CustomTextFormField(
  //     controller: reasonController,
  //     hintText: 'Enter reason for leave...',
  //     labelText: 'Reason for Leave *',
  //     prefixIcon: Icons.edit_note_rounded,
  //     maxLines: 3,
  //     keyboardType: TextInputType.multiline,
  //   );
  // }

   Widget _buildReasonField() {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // ==========================================
      // REASON HEADER WITH LANGUAGE DROPDOWN
      // ==========================================

      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: _sectionTitle(
              Icons.edit_note_rounded,
              'Reason for Leave *',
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
              color: primaryGreen.withValues(alpha: 0.06),

              borderRadius: BorderRadius.circular(10),

              border: Border.all(
                color: primaryGreen.withValues(alpha: 0.25),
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
                  color: primaryGreen,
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
      // REASON TEXT FIELD
      // ==========================================

      TextFormField(
        controller: reasonController,

        minLines: 3,
        maxLines: 5,

        maxLength: _descriptionLimit,

        readOnly: _voiceActive,

        keyboardType: TextInputType.multiline,

        textCapitalization: TextCapitalization.sentences,

        textAlignVertical: TextAlignVertical.top,

        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: context.primaryTextColor,
        ),

        decoration: InputDecoration(
          hintText: 'Enter reason for leave...',

          hintStyle: TextStyle(
            fontSize: 12,
            color: context.secondaryTextColor,
          ),

          filled: true,

          fillColor: context.appTheme.inputBackground,

          contentPadding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 13,
          ),

          alignLabelWithHint: true,

          isDense: true,

          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: context.borderColor,
            ),
          ),

          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: context.borderColor,
            ),
          ),

          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: primaryGreen,
              width: 1.4,
            ),
          ),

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
                        : primaryGreen.withValues(alpha: 0.10),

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

                    // No manual stop button.
                    onPressed: _voiceActive
                        ? null
                        : _startListening,

                    icon: _speechBusy
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: primaryGreen,
                            ),
                          )
                        : Icon(
                            Icons.mic_rounded,

                            color: _isListening
                                ? Colors.red
                                : primaryGreen,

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
            return 'Please enter reason for leave';
          }

          return null;
        },
      ),

      // ==========================================
      // LISTENING STATUS
      // ==========================================

      if (_isListening)
        Container(
          width: double.infinity,

          margin: const EdgeInsets.only(bottom: 8),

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
            ],
          ),
        ),

      const SizedBox(height: 5),
    ],
  );
}

  // ============================================================
  // BOTTOM BUTTONS
  // ============================================================

  Widget _buildBottomButtons(bool isLoading) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 9),
      decoration: BoxDecoration(
        color: context.cardBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: context.appColors.shadow.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // ==================================================
            // CANCEL
            // ==================================================
            Expanded(
              child: SizedBox(
                height: 42,
                child: OutlinedButton(
                  onPressed: isLoading ? null : () => context.pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.secondaryTextColor,
                    side: BorderSide(color: context.borderColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text("Cancel", style: AppTextStyles.labelLarge),
                ),
              ),
            ),

            const SizedBox(width: 9),

            // ==================================================
            // SUBMIT
            // ==================================================
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 42,
                child: ElevatedButton(
                 // onPressed: isLoading ? null : _submit,

                  onPressed: isLoading || _voiceActive? null: _submit,

                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryGreen,
                    foregroundColor: context.onPrimaryColor,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: isLoading
                      ? SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: context.onPrimaryColor,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.send_rounded, size: 16),
                            SizedBox(width: 6),
                            Text(
                              "Submit Leave",
                              style: AppTextStyles.labelLarge,
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
