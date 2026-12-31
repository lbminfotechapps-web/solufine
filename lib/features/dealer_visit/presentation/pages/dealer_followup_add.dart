import 'package:dio/dio.dart';
import 'package:solufine/core/api_constant/api_client.dart';
import 'package:solufine/core/api_constant/dio_client.dart';
import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'package:solufine/features/visiting_card/domain/entities/visiting_card_entity.dart';

import 'dealer_additional_information_dialog.dart';
import 'package:solufine/core/theme/typography/app_text_styles.dart';
import 'dart:convert';
import 'dart:io';

import 'package:solufine/core/di/auth_di.dart';
import 'package:solufine/core/location_tracking/app_database.dart';
import 'package:solufine/core/location_tracking/location_repository.dart';
import 'package:solufine/core/secure_storage/secure_storage.dart';
import 'package:solufine/core/theme/app_theme_context.dart';
import 'package:solufine/core/utility/appdialog.dart';
import 'package:solufine/core/utility/app_image_picker.dart';
import 'package:solufine/core/utility/data_list.dart';
import 'package:solufine/core/utility/device_info_util.dart';
import 'package:solufine/core/utility/location_util.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';
import 'package:solufine/core/utility/widgets/custom_button.dart';
import 'package:solufine/core/utility/widgets/custom_dropdown.dart';
import 'package:solufine/core/utility/widgets/custom_textformfield.dart';
import 'package:solufine/features/dealer_visit/presentation/bloc/add_dealer_visit_bloc.dart';
import 'package:solufine/features/dealer_visit/presentation/bloc/add_dealer_visit_event.dart';
import 'package:solufine/features/dealer_visit/presentation/bloc/add_dealer_visit_state.dart';
import 'package:solufine/features/farmer/farmerregistration/domain/entity/district_entity.dart';
import 'package:solufine/features/farmer/farmerregistration/domain/entity/state_entity.dart';
import 'package:flutter/material.dart';
import 'package:solufine/features/future_dealer/domain/entities/future_dealer_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:solufine/features/home/presentation/quick_aceess_bloc/quick_access_event.dart';
import 'package:solufine/features/home/presentation/quick_aceess_bloc/quick_acess_bloc.dart';

import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:characters/characters.dart';
import 'dart:async';

class DealerFollowupAdd extends StatefulWidget {
  const DealerFollowupAdd({super.key, this.futureDealer});

  final FutureDealerEntity? futureDealer;

  @override
  State<DealerFollowupAdd> createState() => _DealerFollowupAddState();
}

class _DealerFollowupAddState extends State<DealerFollowupAdd> {
  DealerAdditionalInformation? _additionalInformation;

  Future<void> _openAdditionalInformation() async {
    FocusScope.of(context).unfocus();
    final result = await showDialog<DealerAdditionalInformation>(
      context: context,
      builder: (_) => DealerAdditionalInformationDialog(
        initialValue: _additionalInformation,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _additionalInformation = result);
  }

  // ==============================================
// FUTURE DEALER BUTTON VISIBILITY
// ==============================================

  bool _showFutureDealerButton = false;

  final TextEditingController shopNameController = TextEditingController();

  final TextEditingController dealerCodeController = TextEditingController();

  final TextEditingController ownerNameController = TextEditingController();

  final TextEditingController mobileController = TextEditingController();

  final TextEditingController alternateMobileController =
      TextEditingController();

  final TextEditingController gstController = TextEditingController();

  final TextEditingController emailController = TextEditingController();

  final TextEditingController addressController = TextEditingController();

  final TextEditingController dateController = TextEditingController();
  final TextEditingController remarkController = TextEditingController();
  String? _selectedStateId = '0';
  String? _selectedDistrictId = '0';
  String? _selectedTalukaId = '0';
  String? userId;
  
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

bool _isScanningVisitingCard = false;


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

   // ==============================================
  // NEW: FETCH FUTURE DEALER BUTTON VISIBILITY
  // ==============================================

  _fetchFutureDealerVisibility();

    final dealer = widget.futureDealer;
    if (dealer != null) _fillFutureDealer(dealer);
    _loadStates();
    getGeoAddress();
  }

  bool _submitted = false;
  bool _submissionCompleted = false;

  void _focusFirstInvalidField() {
    for (final entry in _fieldKeys.entries) {
      final field = entry.value.currentState;
      if (field != null && field.hasError) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;

          _fieldFocus[entry.key]!.requestFocus();
          final fieldContext = entry.value.currentContext;
          if (fieldContext != null) {
            Scrollable.ensureVisible(
              fieldContext,
              alignment: 0.2,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          }
        });
        break;
      }
    }
  }

  void _submit() async {
    if (isLoading || _submissionCompleted) return;
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) {
      _focusFirstInvalidField();
      return;
    }

    FocusScope.of(context).unfocus();

    if (_selectedStateId == null || _selectedStateId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select state', style: AppTextStyles.body),
        ),
      );
      return;
    }

    if (_selectedDistrictId == null || _selectedDistrictId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select district', style: AppTextStyles.body),
        ),
      );
      return;
    }

    if (_selectedTalukaId == null || _selectedTalukaId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select taluka', style: AppTextStyles.body),
        ),
      );
      return;
    }
    // Lock before device/location lookups yield to another tap.
    setState(() {
      isLoading = true;
      _submissionSent = false;
    });

    try {
      final batteryInfo = await DeviceInfoUtil.instance.getBatteryInfo();

      final networkInfo = await DeviceInfoUtil.instance.getNetworkInfo();

      final position = await LocationUtil.instance.getCurrentLocation();

      String latitude = '';
      String longitude = '';
      String address = '';

      if (position != null) {
        latitude = position.latitude.toString();
        longitude = position.longitude.toString();

        address = await LocationUtil.instance.getAddress(
          position.latitude,
          position.longitude,
        );
      }

      debugPrint('================================');
      debugPrint('FARMER REGISTRATION - ALL PARAMS');
      debugPrint('================================');

      debugPrint('FARMER LATTTT - $latitude');
      debugPrint('FARMER LONG - $longitude');
      debugPrint('================================');

      debugPrint('fld_address: ${addressController.text.trim()}');

      debugPrint('fld_category_id: ');
      debugPrint('state: ${_selectedStateId ?? '0'}');
      debugPrint('fld_demo_type_id: ');
      debugPrint('district: ${_selectedDistrictId ?? '0'}');
      debugPrint('taluka: ${_selectedTalukaId ?? '0'}');

      debugPrint('campaign_radio: Yes');

      // Mobile / contact
      debugPrint('fld_mobile_no: ${mobileController.text.trim()}');
      debugPrint('fld_mobile_no2: ${alternateMobileController.text.trim()}');
      debugPrint('fld_email_id: ${emailController.text.trim()}');

      debugPrint('geoAddress: $address');
      debugPrint('meetingLocation: ');
      debugPrint('marketNearby: ');

      // Other farmer details
      debugPrint('fld_tractor_mode: ');

      debugPrint('aadhaarNo: ');
      debugPrint('remark: ${remarkController.text.trim()}');

      debugPrint('selectedCattleId: ');
      debugPrint('selectedCattleCount: ');

      // Crop details
      debugPrint('--------------------------------');
      debugPrint('SELECTED CROP DETAILS');
      debugPrint('--------------------------------');

      // Location
      debugPrint('--------------------------------');
      debugPrint('LOCATION');
      debugPrint('--------------------------------');

      debugPrint('latitude: $latitude');
      debugPrint('longitude: $longitude');

      debugPrint('networkLatitude: $latitude');
      debugPrint('networkLongitude: $longitude');

      debugPrint('gpsLatitude: $latitude');
      debugPrint('gpsLongitude: $longitude');

      debugPrint('differenceByAndroid: 0.0');

      // Device information
      debugPrint('--------------------------------');
      debugPrint('DEVICE INFORMATION');
      debugPrint('--------------------------------');

      debugPrint('strNetworkInfo: $networkInfo');
      debugPrint('strBatteryInfo: $batteryInfo');

      // Activity
      debugPrint('activityId: 2');

      // Image
      debugPrint('--------------------------------');
      debugPrint('IMAGE');
      debugPrint('--------------------------------');

      debugPrint(
        'selfie_capture_image: '
        '${_uploadedImage?.path ?? 'No image selected'}',
      );

      debugPrint('================================');
      debugPrint('END FARMER REGISTRATION PARAMS');
      debugPrint('================================');

      debugPrint('================================');

      final userData = await SecureStorage.instance.getUserData();

      final userId = int.tryParse(userData?['user_id']?.toString() ?? '');

      debugPrint('User ID: $userId');

      if (!mounted) return;
      context.read<AddDealerVisitBlock>().add(
        AddDealerFollowUpEvent(
          userId: userId.toString(),
          type: 'Dealer',
          outletName: shopNameController.text.trim(),
          contactPerson: ownerNameController.text.trim(),
          gstNo: gstController.text.trim().toUpperCase(),
          mobileNo: mobileController.text.trim(),
          mobileNo2: alternateMobileController.text.trim(),
          emailId: emailController.text.trim(),
          address: addressController.text.trim(),
          state: _selectedStateId.toString(),
          district: _selectedDistrictId.toString(),
          taluka: _selectedTalukaId.toString(),
          remark: remarkController.text.trim(),
          city: '',
          latitude: latitude,
          longitude: longitude,
          networkLatitude: latitude,
          networkLongitude: longitude,
          gpsLatitude: latitude,
          gpsLongitude: longitude,
          geoAddress: address,
          differenceByAndroid: '0.0',
          mobileInfo: '',
          mobileImei: '',
          followUpDate: dateController.text.trim(),
          followUpType: _selectedFollowUpType.toString(),
          strNetworkInfo: '',
          strBatteryInfo: batteryInfo,
          registrationType: _selectedDealerType.toString(),
          flag: '1',
          dealerCode: _selectedDealerType == 'EXISTING'
              ? dealerCodeController.text.trim()
              : '',
          dealerCategory: _additionalInformation?.classification ?? '',
          dealerAdditionalJson: jsonEncode(
            _additionalInformation?.salesPotential
                    .map(
                      (item) => {
                        'product_id': item.productId,
                        'amount': item.amount,
                      },
                    )
                    .toList() ??
                [],
          ),
          activityId: '1',
          selfieCaptureImage: _uploadedImage?.path ?? '',
        ),
      );
      _submissionSent = true;

      debugPrint('================================');
      debugPrint('FARMER SUBMIT EVENT SENT');
      debugPrint('================================');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        _submissionSent = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString(), style: AppTextStyles.body)),
      );
    }
  }

  String latitude = '';
  String longitude = '';
  String address = '';

  Future<String> _getStoredLocations() async {
    try {
      final int? parsedUserId = int.tryParse(userId.toString());

      if (parsedUserId == null) {
        debugPrint('LOCATION: Invalid userId = $userId');
        return '[]';
      }

      final LocationRepository repository = sl<LocationRepository>();

      final List<LocationHistoryData> locations = await repository
          .getAllLocations(parsedUserId);

      debugPrint('========================================');
      debugPrint('DEALER VISIT - STORED LOCATIONS');
      debugPrint('TOTAL LOCATIONS: ${locations.length}');
      debugPrint('========================================');

      for (final location in locations) {
        debugPrint(
          'ID: ${location.id} | '
          'Lat: ${location.latitude} | '
          'Lng: ${location.longitude} | '
          'Time: ${location.capturedAt} | '
          'Accuracy: ${location.accuracy} | '
          'Provider: ${location.provider} | '
          'Address: ${location.geoAddress} | '
          'Distance: ${location.distance}',
        );
      }

      // ============================================================
      // CREATE DATA FOR STORE LOCATION API
      // ============================================================

      final List<Map<String, dynamic>> locationList = locations.map((location) {
        return {
          'latitude': location.latitude,
          'longitude': location.longitude,
          'time': location.capturedAt,
          'accuracy': location.accuracy,
          'provider': location.provider,
          'address': location.geoAddress,
          'distance': location.distance,
        };
      }).toList();

      // ============================================================
      // JSON ARRAY -> STRING
      // ============================================================

      final String strAllLocations = jsonEncode(locationList);

      debugPrint('========================================');
      debugPrint('STR ALL LOCATIONS');
      debugPrint('TOTAL: ${locations.length}');
      debugPrint(strAllLocations);
      debugPrint('========================================');

      return strAllLocations;
    } catch (e, stackTrace) {
      debugPrint('========================================');
      debugPrint('GET STORED LOCATIONS ERROR');
      debugPrint('$e');
      debugPrint('$stackTrace');
      debugPrint('========================================');

      return '[]';
    }
  }


Future<void> _fetchFutureDealerVisibility() async {
  bool isVisible = false;

  try {
    debugPrint(
      '========================================',
    );

    debugPrint(
      'FUTURE DEALER VISIBILITY API STARTED',
    );

    // ==========================================
    // CALL API USING EXISTING DIO CLIENT
    // ==========================================

    final response = await DioClient().client.get(
      ApiClient.getHideMenuAxis,
    );

    debugPrint(
      'API STATUS CODE: ${response.statusCode}',
    );

    debugPrint(
      'API RESPONSE: ${response.data}',
    );

    // ==========================================
    // CHECK HTTP STATUS
    // ==========================================

    if (response.statusCode != 200) {
      debugPrint('API HTTP STATUS FAILED');
      return;
    }

    // ==========================================
    // PARSE API RESPONSE
    // ==========================================

    dynamic data = response.data;

    if (data is String) {
      data = jsonDecode(data);
    }

    if (data is! Map) {
      debugPrint('INVALID API RESPONSE');
      return;
    }

    // ==========================================
    // CHECK API STATUS
    // ==========================================

    final status = data['status']
        ?.toString()
        .trim()
        .toLowerCase();

    if (status != 'true' && status != '1') {
      debugPrint('API STATUS FALSE');
      return;
    }

    // ==========================================
    // GET RESULT
    // ==========================================

    final result = data['result'];

    if (result is! List || result.isEmpty) {
      debugPrint('API RESULT EMPTY OR INVALID');
      return;
    }

    final firstRecord = result.first;

    if (firstRecord is! Map) {
      debugPrint('INVALID RESULT RECORD');
      return;
    }

    // ==========================================
    // GET HIDE MENU AXIS
    // ==========================================

    final hideMenuAxis =
        firstRecord['fld_hide_menu_axis']
                ?.toString()
                .trim() ??
            '0';

    debugPrint(
      'FLD_HIDE_MENU_AXIS: $hideMenuAxis',
    );

    // ==========================================
    // MAIN CONDITION
    //
    // 1 = SHOW BUTTON
    // 0 = HIDE BUTTON
    // ==========================================

    isVisible = hideMenuAxis == '1';

    debugPrint(
      'FUTURE DEALER BUTTON VISIBLE: $isVisible',
    );

  } on DioException catch (error) {

    debugPrint(
      'FUTURE DEALER DIO ERROR: ${error.message}',
    );

    debugPrint(
      'FUTURE DEALER ERROR RESPONSE: '
      '${error.response?.data}',
    );

  } catch (error, stackTrace) {

    debugPrint(
      'FUTURE DEALER ERROR: $error',
    );

    debugPrintStack(
      stackTrace: stackTrace,
    );

  } finally {

    if (mounted) {
      setState(() {
        _showFutureDealerButton = isVisible;
      });

      debugPrint(
        'FINAL FUTURE DEALER VISIBILITY: '
        '$_showFutureDealerButton',
      );
    }

    debugPrint(
      '========================================',
    );
  }
}



  // @override
  // void dispose() {
  //   for (final node in _fieldFocus.values) {
  //     node.dispose();
  //   }
  //   shopNameController.dispose();
  //   dealerCodeController.dispose();
  //   ownerNameController.dispose();
  //   mobileController.dispose();
  //   alternateMobileController.dispose();
  //   gstController.dispose();
  //   emailController.dispose();
  //   addressController.dispose();
  //   dateController.dispose();
  //   remarkController.dispose();
  //   super.dispose();
  // }

   @override
  void dispose() {
   for (final node in _fieldFocus.values) {
      node.dispose();
    }
    shopNameController.dispose();
    dealerCodeController.dispose();
    ownerNameController.dispose();
    mobileController.dispose();
    alternateMobileController.dispose();
    gstController.dispose();
    emailController.dispose();
    addressController.dispose();
    dateController.dispose();
    remarkController.dispose();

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

 if (_voiceActive ||
    _disposed ||
    !mounted ||
    isLoading) {
  return;
}

  if (remarkController.text.characters.length >=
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
        remarkController.text.trim();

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
        remarkController.value = TextEditingValue(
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

    remarkController.clear();

    _previousDescription = '';
    _lastRecognizedWords = '';
    _hasSpoken = false;
  });

  debugPrint('VOICE LANGUAGE CHANGED: $_selectedLanguage');
}


// ============================================================
// REMARK WITH SPEECH TO TEXT
// ============================================================

Widget _buildRemarkCard() {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,

    children: [
      // ======================================================
      // REMARK HEADER WITH LANGUAGE DROPDOWN
      // ======================================================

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

          // ==================================================
          // LANGUAGE DROPDOWN
          // ==================================================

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

                onChanged: _voiceActive || isLoading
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

      SizedBox(height: 10.h),

      // ======================================================
      // REMARK TEXT FIELD
      // ======================================================

      TextField(
        controller: remarkController,
        minLines: 3,
        maxLines: 5,
        maxLength: _descriptionLimit,

        readOnly: _voiceActive || isLoading,

        keyboardType: TextInputType.multiline,

        textCapitalization: TextCapitalization.sentences,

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

          // ==================================================
          // REMARK PREFIX ICON
          // ==================================================

          prefixIcon: Padding(
            padding: EdgeInsets.only(bottom: 35.h),

            child: Icon(
              Icons.edit_note_rounded,

              size: 21.sp,

              color: context.appPrimary,
            ),
          ),

          contentPadding: EdgeInsets.all(13.w),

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

          // ==================================================
          // MICROPHONE BUTTON - AUTOMATIC STOP
          // ==================================================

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

                    // Start recognition only.
                    // No manual stop button.

                    onPressed: _voiceActive || isLoading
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

      // ======================================================
      // LISTENING STATUS - AUTOMATIC STOP
      // ======================================================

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
  );
}

// =====================================================





  Future<void> getGeoAddress() async {
    final position = await LocationUtil.instance.getCurrentLocation();

    if (position != null) {
      latitude = position.latitude.toString();
      longitude = position.longitude.toString();

      address = await LocationUtil.instance.getAddress(
        position.latitude,
        position.longitude,
      );
      if (mounted && addressController.text.isEmpty) {
        addressController.text = address;
      }
    }
  }

  Future<void> _loadStates() async {
    await getUserId();
  }

  Future<void> getUserId() async {
    try {
      final userData = await SecureStorage.instance.getUserData();

      debugPrint('USER DATA: $userData');

      if (!mounted) return;

      setState(() {
        userId = userData?['user_id']?.toString();
      });

      debugPrint('LOGGED IN USER ID: $userId');
    } catch (e) {
      debugPrint('GET USER DATA ERROR: $e');

      if (!mounted) return;

      setState(() {
        userId = null;
      });
    }

    context.read<AddDealerVisitBlock>().add(
      StateListEvent(userId: userId.toString()),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: DateTime(2100),
    );

    if (selectedDate == null) return;

    setState(() {
      dateController.text = DateFormat('dd-MM-yyyy').format(selectedDate);
    });
  }

  String? _selectedDealerType;
  String? _selectedFollowUpType;

  Future<void> _captureImage() async {
    try {
      debugPrint('================================');
      debugPrint('OPENING CAMERA');

      final File? newFile = await AppImagePicker.instance.pickFromCamera();

      if (newFile == null) {
        debugPrint('CAMERA CANCELLED');
        return;
      }

      final String capturedImagePath = newFile.path;

      // Check file
      if (!await newFile.exists()) {
        debugPrint('CAPTURED IMAGE NOT FOUND: $capturedImagePath');

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Captured image not found',
              style: AppTextStyles.body,
            ),
          ),
        );

        return;
      }

      debugPrint('NEW IMAGE PATH: $capturedImagePath');
      debugPrint('NEW IMAGE SIZE: ${await newFile.length()} bytes');

      // ============================================
      // OLD IMAGE
      // ============================================

      final File? oldImage = _uploadedImage;

      if (!mounted) return;

      // ============================================
      // SET NEW IMAGE
      // ============================================

      setState(() {
        _uploadedImage = newFile;
      });

      // ============================================
      // DELETE PREVIOUS CAMERA IMAGE
      // ============================================

      if (oldImage != null && oldImage.path != capturedImagePath) {
        try {
          if (await oldImage.exists()) {
            final String oldPath = oldImage.path;

            await oldImage.delete();

            debugPrint('OLD CAMERA IMAGE DELETED: $oldPath');
          }
        } catch (e) {
          debugPrint('OLD IMAGE DELETE ERROR: $e');
        }
      }

      debugPrint('CURRENT IMAGE: ${_uploadedImage?.path}');
      debugPrint('================================');
    } catch (e, stackTrace) {
      debugPrint('CAMERA ERROR: $e');
      debugPrint('$stackTrace');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to capture image', style: AppTextStyles.body),
        ),
      );
    }
  }

  File? _uploadedImage;
  bool _submissionSent = false;
  bool isLoading = false;
  final _formKey = GlobalKey<FormState>();
  static const _fieldOrder = [
    'dealerType',
    'shop',
    'mobile',
    'alternate',
    'gst',
    'email',
    'address',
    'state',
    'district',
    'taluka',
    'date',
    'followUpType',
    'photo',
  ];
  final _fieldKeys = {
    for (final name in _fieldOrder) name: GlobalKey<FormFieldState>(),
  };
  final _fieldFocus = {for (final name in _fieldOrder) name: FocusNode()};

  void _onDistrictSelected(String? districtId, AddDealerVisitState state) {
    if (districtId == null || districtId.isEmpty) {
      return;
    }

    debugPrint('================================');
    debugPrint('DISTRICT SELECTED');
    debugPrint('DISTRICT ID: $districtId');
    debugPrint('================================');

    if (districtId == '0') {
      setState(() {
        _selectedDistrictId = '0';
        _selectedTalukaId = '0';
      });

      debugPrint('Select District selected');
      debugPrint('Taluka reset to Select Taluka');

      return;
    }

    DistrictEntity? selectedDistrict;

    for (final district in state.districtList) {
      if (district.fldDistId == districtId) {
        selectedDistrict = district;
        break;
      }
    }

    if (selectedDistrict == null) {
      debugPrint('Selected district not found');
      return;
    }

    debugPrint('DISTRICT NAME: ${selectedDistrict.fldDistName}');

    debugPrint('TALUKA COUNT: ${selectedDistrict.taluka.length}');

    setState(() {
      _selectedDistrictId = districtId;

      _selectedTalukaId = '0';
    });
  }

  void _onStateSelected(String? stateId, AddDealerVisitState state) async {
    if (stateId == null || stateId.isEmpty) {
      return;
    }

    debugPrint('================================');
    debugPrint('STATE SELECTED');
    debugPrint('New State ID: $stateId');
    debugPrint('================================');

    if (stateId == '0') {
      setState(() {
        _selectedStateId = '0';
        _selectedDistrictId = '0';
        _selectedTalukaId = '0';
      });

      return;
    }

    setState(() {
      _selectedStateId = stateId;

      _selectedDistrictId = '0';
      _selectedTalukaId = '0';
    });

    final userData = await SecureStorage.instance.getUserData();

    final int? userId = int.tryParse(userData?['user_id']?.toString() ?? '');

    if (userId == null) {
      debugPrint('Invalid user ID');
      return;
    }

    if (!mounted) return;
    // Load districts for NEW state
    context.read<AddDealerVisitBlock>().add(
      DistrictEvent(userId: userId.toString(), stateId: stateId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: CustomAppBar(
        title: 'Dealer Registration Form',
        showBackButton: true,
        onBackTap: () => Navigator.pop(context),
      ),
      resizeToAvoidBottomInset: true,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton:
          BlocBuilder<AddDealerVisitBlock, AddDealerVisitState>(
            builder: (context, state) {
              return Padding(
                padding: const EdgeInsets.only(left: 16, right: 16),
                child: CustomButton(
                  text: 'Register Dealer',
                  onPressed: isLoading || _submissionCompleted ? null : _submit,
                  isLoading: isLoading,

                  backgroundColor: context.primaryColor,
                  textColor: context.onPrimaryColor,
                ),
              );
            },
          ),
      body: BlocConsumer<AddDealerVisitBlock, AddDealerVisitState>(
        listener: (context, state) async {
          if (!_submissionSent &&
              state.addLeaveStatus == AddDealerVisitStatus.success &&
              (_selectedStateId == null || _selectedStateId == '0')) {
            final stateIds = state.statentity
                .map((item) => item.stateId.trim())
                .where((id) => id.isNotEmpty && id != '0')
                .toSet();
            if (stateIds.length == 1) {
              _onStateSelected(stateIds.single, state);
            }
          }

          if (!isLoading || !_submissionSent) return;
          if (state.addLeaveStatus == AddDealerVisitStatus.dealerAddedSuccess) {
            _clearCapturedImage();
            setState(() {
              _submissionCompleted = true;
              isLoading = false;
              _submissionSent = false;
            });

            final String strAllLocations = await _getStoredLocations();
            if (!mounted || !context.mounted) return;

            debugPrint('========================================');
            debugPrint('CALLING STORE TRACK LOCATION API');
            debugPrint('USER ID: $userId');

            debugPrint('STR ALL LOCATIONS: $strAllLocations');
            debugPrint('========================================');

            context.read<QuickAcessBloc>().add(
              StoreTrackLocation(userId.toString(), '', strAllLocations),
            );
            AppDialog.show(
              context: context,
              message:'Dealer Register Successfully',
              onButtonPressed: () => context.push('/visits'),
            );
          }
          // ============================================
          // API ERROR
          // ============================================
          else if (state.addLeaveStatus == AddDealerVisitStatus.failure) {
            setState(() {
              isLoading = false;
              _submissionSent = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: context.appColors.error,
                content: Text(
                  state.errorMessage ?? 'Submission failed',
                  style: AppTextStyles.body.copyWith(
                    color: context.appColors.onError,
                  ),
                ),
              ),
            );
          }
        },
        builder: (context, state) {
          DistrictEntity? selectedDistrict;

          if (_selectedDistrictId != null && _selectedDistrictId != '0') {
            for (final district in state.districtList) {
              if (district.fldDistId == _selectedDistrictId) {
                selectedDistrict = district;
                break;
              }
            }
          }
          final uniqueStates = <String, StateEntity>{};

          for (final item in state.statentity) {
            final id = item.stateId.trim();

            if (id.isEmpty) {
              continue;
            }

            if (!uniqueStates.containsKey(id)) {
              uniqueStates[id] = item;
            }
          }

          final stateItems = uniqueStates.values
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item.stateId.trim(),
                  child: Text(item.stateName, style: AppTextStyles.input),
                ),
              )
              .toList();
          final talukaList = selectedDistrict?.taluka ?? [];

          final districtItems = [
            DropdownMenuItem<String>(
              value: '0',
              child: Text('Select District', style: AppTextStyles.inputHint),
            ),

            ...state.districtList
                .where((district) => district.fldDistId != '0')
                .map(
                  (district) => DropdownMenuItem<String>(
                    value: district.fldDistId,
                    child: Text(
                      district.fldDistName,
                      style: AppTextStyles.input,
                    ),
                  ),
                ),
          ];

          final talukaItems = [
            DropdownMenuItem<String>(
              value: '0',
              child: Text('Select Taluka', style: AppTextStyles.inputHint),
            ),

            ...talukaList
                .where((taluka) => taluka.fldTalukaId != '0')
                .map(
                  (taluka) => DropdownMenuItem<String>(
                    value: taluka.fldTalukaId,
                    child: Text(taluka.fldName, style: AppTextStyles.input),
                  ),
                ),
          ];
          final dealerTypeItems = dealerTypeStatus.map((status) {
            return DropdownMenuItem<String>(
              value: status,
              child: Text(status, style: AppTextStyles.input),
            );
          }).toList();

          final followUpTypeItem = followUpType.map((status) {
            return DropdownMenuItem<String>(
              value: status,
              child: Text(status, style: AppTextStyles.input),
            );
          }).toList();
          return SafeArea(
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,

              // autovalidateMode: _submitted
              //     ? AutovalidateMode.always
              //     : AutovalidateMode.disabled,
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(left: 16, right: 16),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    SizedBox(height: 10.h),

                   
                    //   Row(
                    //     crossAxisAlignment: CrossAxisAlignment.center,

                    //     children: [
                    //       Expanded(
                    //         child: Text(
                    //           'Dealer Type *',

                    //           style: AppTextStyles.labelLarge.copyWith(
                    //             color: context.primaryTextColor,
                    //           ),
                    //         ),
                    //       ),

                    //       SizedBox(width: 8.w),

                    //       _buildFutureDealerButton(),
                    //     ],
                    //   ),

                    // SizedBox(height: 10.h),


                      // ======================================================
                      // DEALER TYPE TITLE AND VISITING CARD SCANNER
                      // ======================================================

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,

                        children: [

                          // ==============================================
                          // EXISTING DEALER TYPE TITLE
                          // ==============================================

                          Expanded(
                            child: Text(
                              'Dealer Type *',

                              style: AppTextStyles.labelLarge.copyWith(
                                color: context.primaryTextColor,
                              ),
                            ),
                          ),

                          // ==============================================
                          // NEW: SCAN VISITING CARD BUTTON VISIBILITY
                          //
                          // API VALUE 1 = SHOW
                          // API VALUE 0 = HIDE
                          // ==============================================

                          if (_showFutureDealerButton) ...[

                            SizedBox(width: 8.w),

                            _buildFutureDealerButton(),

                          ],
                        ],
                      ),

                      SizedBox(height: 10.h),


                    CustomDropdown<String>(
                      value: _selectedDealerType,

                      hintText: 'Select Dealer Type',
                      fieldKey: _fieldKeys['dealerType'],
                      focusNode: _fieldFocus['dealerType'],

                      prefixIcon: Icons.person_outline,

                      enabled: true,

                      items: dealerTypeItems,

                      onChanged: (value) {
                        setState(() {
                          _selectedDealerType = value;
                          if (value != 'EXISTING') {
                            dealerCodeController.clear();
                          }
                        });

                        debugPrint(
                          'Selected Farmer Status: $_selectedDealerType',
                        );
                      },

                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please select Dealer type';
                        }

                        return null;
                      },
                    ),

                    SizedBox(height: 10.h),
                    CustomTextFormField(
                      controller: shopNameController,
                      hintText: 'Shop Name *',
                      fieldKey: _fieldKeys['shop'],
                      focusNode: _fieldFocus['shop'],
                      labelText: 'Shop Name *',
                      prefixIcon: Icons.shop,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter Shop name';
                        }

                        return null;
                      },
                    ),

                    SizedBox(height: 10.h),

                    if (_selectedDealerType == 'EXISTING') ...[
                      CustomTextFormField(
                        controller: dealerCodeController,
                        hintText: 'Dealer Code',
                        labelText: 'Dealer Code',
                        prefixIcon: Icons.person_outline,
                      ),
                      SizedBox(height: 10.h),
                    ],

                    CustomTextFormField(
                      controller: ownerNameController,
                      hintText: 'Owner Name',
                      labelText: 'Owner Name',
                      prefixIcon: Icons.person_2_outlined,
                      maxLines: 1,
                    ),

                    SizedBox(height: 10.h),

                    CustomTextFormField(
                      maxLength: 10,
                      controller: mobileController,
                      hintText: 'Mobile No *',
                      fieldKey: _fieldKeys['mobile'],
                      focusNode: _fieldFocus['mobile'],
                      labelText: 'Mobile No *',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        final mobileNumber = value?.trim() ?? '';

                        if (mobileNumber.isEmpty) {
                          return 'Please enter mobile number';
                        }

                        if (!RegExp(r'^\d{10}$').hasMatch(mobileNumber)) {
                          return 'Enter valid 10 digit mobile number';
                        }

                        return null;
                      },
                    ),

                    SizedBox(height: 10.h),

                    CustomTextFormField(
                      maxLength: 10,
                      controller: alternateMobileController,
                      hintText: 'Alternate Mobile No',
                      fieldKey: _fieldKeys['alternate'],
                      focusNode: _fieldFocus['alternate'],
                      labelText: 'Alternate Mobile No',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        final mobileNumber = value?.trim() ?? '';

                        if (mobileNumber.isEmpty) {
                          return null;
                        }

                        if (!RegExp(r'^\d{10}$').hasMatch(mobileNumber)) {
                          return 'Enter valid 10 digit mobile number';
                        }

                        return null;
                      },
                    ),

                    SizedBox(height: 10.h),

                    CustomTextFormField(
                      controller: gstController,
                      hintText: 'GST No',
                      fieldKey: _fieldKeys['gst'],
                      focusNode: _fieldFocus['gst'],
                      labelText: 'GST No',
                      prefixIcon: Icons.receipt_long_outlined,
                      keyboardType: TextInputType.text,
                      maxLength: 15,
                      validator: (value) {
                        final gst = value?.trim().toUpperCase() ?? '';
                        if (gst.isEmpty) return null;
                        if (!RegExp(
                          r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$',
                        ).hasMatch(gst)) {
                          return 'Enter a valid 15-character GST number';
                        }
                        return null;
                      },
                    ),

                    SizedBox(height: 10.h),

                    CustomTextFormField(
                      controller: emailController,
                      hintText: 'Email Id',
                      fieldKey: _fieldKeys['email'],
                      focusNode: _fieldFocus['email'],
                      labelText: 'Email Id',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return null;
                        }

                        final emailRegex = RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        );

                        if (!emailRegex.hasMatch(value.trim())) {
                          return 'Enter valid email address';
                        }

                        return null;
                      },
                    ),

                    SizedBox(height: 10.h),

                    CustomTextFormField(
                      controller: addressController,
                      hintText: 'Address *',
                      fieldKey: _fieldKeys['address'],
                      focusNode: _fieldFocus['address'],
                      labelText: 'Address',
                      maxLines: null,
                      prefixIcon: Icons.home_outlined,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter address';
                        }

                        return null;
                      },
                    ),

                    SizedBox(height: 10.h),

                    Text(
                      'State *',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: context.primaryTextColor,
                      ),
                    ),

                    SizedBox(height: 10.h),
                    CustomDropdown<String>(
                      value: _selectedStateId == '0' ? null : _selectedStateId,

                      hintText: 'Select State',
                      fieldKey: _fieldKeys['state'],
                      focusNode: _fieldFocus['state'],

                      prefixIcon: Icons.map_outlined,

                      compactItems: true,
                      items: stateItems,

                      onChanged: (value) {
                        _onStateSelected(value, state);
                      },

                      validator: (value) {
                        if (value == null || value == '0') {
                          return 'Please select state';
                        }

                        return null;
                      },
                    ),

                    // CustomDropdown<String>(
                    //   value: _selectedStateId == '0' ? null : _selectedStateId,

                    //   hintText: 'Select State',

                    //   prefixIcon: Icons.map_outlined,

                    //   items: state.statentity.map((item) {
                    //     return DropdownMenuItem<String>(
                    //       value: item.stateId,
                    //       child: Text(item.stateName),
                    //     );
                    //   }).toList(),

                    //   onChanged: _onStateSelected,

                    //   validator: (value) {
                    //     if (value == null || value == '0') {
                    //       return 'Please select state';
                    //     }

                    //     return null;
                    //   },
                    // ),
                    SizedBox(height: 10.h),

                    Text(
                      'District *',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: context.primaryTextColor,
                      ),
                    ),

                    SizedBox(height: 10.h),

                    CustomDropdown<String>(
                      value: _selectedDistrictId == '0'
                          ? null
                          : _selectedDistrictId,
                      hintText: 'Select District',
                      fieldKey: _fieldKeys['district'],
                      focusNode: _fieldFocus['district'],
                      prefixIcon: Icons.location_city_outlined,
                      enabled:
                          _selectedStateId != null && _selectedStateId != '0',
                      compactItems: true,
                      items: districtItems,
                      onChanged: (value) {
                        _onDistrictSelected(value, state);
                      },
                      validator: (value) {
                        if (value == null || value == '0') {
                          return 'Please select district';
                        }

                        return null;
                      },
                    ),

                    SizedBox(height: 10.h),

                    Text(
                      'Taluka *',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: context.primaryTextColor,
                      ),
                    ),

                    SizedBox(height: 10.h),
                    CustomDropdown<String>(
                      value: _selectedTalukaId == '0'
                          ? null
                          : _selectedTalukaId,
                      hintText: 'Select Taluka',
                      fieldKey: _fieldKeys['taluka'],
                      focusNode: _fieldFocus['taluka'],
                      prefixIcon: Icons.location_on_outlined,
                      enabled:
                          _selectedDistrictId != null &&
                          _selectedDistrictId != '0' &&
                          talukaList.isNotEmpty,
                      compactItems: true,
                      items: talukaItems,
                      onChanged: (value) {
                        setState(() {
                          _selectedTalukaId = value ?? '0';
                        });

                        debugPrint('Selected Taluka ID: $_selectedTalukaId');
                      },
                      validator: (value) {
                        if (value == null || value == '0') {
                          return 'Please select taluka';
                        }

                        return null;
                      },
                    ),

                    SizedBox(height: 10.h),

                    _textField(
                      controller: dateController,
                      hintText: 'Next Followup Date *',
                      fieldKey: _fieldKeys['date'],
                      focusNode: _fieldFocus['date'],
                      icon: Icons.calendar_today_outlined,
                      readOnly: true,
                      // suffixIcon: Icons.calendar_month_outlined,
                      onSuffixIconTap: _pickDate,
                      onTap: _pickDate,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please select date';
                        }

                        return null;
                      },
                    ),
                    SizedBox(height: 10.h),

                    Text(
                      'Follow Up Type *',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: context.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: 5.h),
                    CustomDropdown<String>(
                      value: _selectedFollowUpType,
                      hintText: 'Follow Up Type',
                      fieldKey: _fieldKeys['followUpType'],
                      focusNode: _fieldFocus['followUpType'],
                      prefixIcon: Icons.event_note_outlined,
                      enabled: true,
                      items: followUpTypeItem,
                      onChanged: (value) {
                        setState(() {
                          _selectedFollowUpType = value;
                        });

                        debugPrint(
                          'Selected Follow Up Type: $_selectedFollowUpType',
                        );
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please select follow up type';
                        }

                        return null;
                      },
                    ),

                    SizedBox(height: 10.h),

                    // Upload photo
                    FormField<bool>(
                      key: _fieldKeys['photo'],
                      initialValue: _uploadedImage != null,
                      validator: (_) {
                        if (_uploadedImage == null) {
                          return 'Please upload an image';
                        }

                        return null;
                      },
                      builder: (field) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _uploadPhotoCard(),
                            if (field.hasError)
                              Padding(
                                padding: EdgeInsets.only(left: 16.w, top: 4.h),
                                child: Text(
                                  field.errorText!,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: context.appColors.error,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    SizedBox(height: 10.h),

                    OutlinedButton.icon(
                      onPressed: isLoading ? null : _openAdditionalInformation,
                      icon: const Icon(Icons.info_outline),
                      label: const Text('Additional information'),
                    ),
                    if (_additionalInformation != null)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                        child: Text(
                          'Classification: ${_additionalInformation!.classification} | '
                          'Sales potential: ${_additionalInformation!.salesPotential.length} products',
                          style: AppTextStyles.body,
                        ),
                      ),
                    SizedBox(height: 10.h),
                    // CustomTextFormField(
                    //   controller: remarkController,
                    //   hintText: 'Remark',
                    //   labelText: "Remark",
                    //   prefixIcon: Icons.note,
                    //   maxLines: 2,
                    // ),


                    // REMARK WITH SPEECH TO TEXT
                    _buildRemarkCard(),
                    SizedBox(height: 100.h),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _textField({
    GlobalKey<FormFieldState>? fieldKey,
    FocusNode? focusNode,
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    String? Function(String?)? validator,
    int maxLines = 1,
    bool enabled = true,
    bool readOnly = false,
    VoidCallback? onTap,
    IconData? suffixIcon,
    VoidCallback? onSuffixIconTap,
  }) {
    return CustomTextFormField(
      fieldKey: fieldKey,
      focusNode: focusNode,
      controller: controller,
      hintText: hintText,
      prefixIcon: icon,
      maxLines: maxLines,
      enabled: enabled,
      readOnly: readOnly,
      onTap: onTap,
      suffixIcon: suffixIcon,
      onSuffixIconTap: onSuffixIconTap,
      validator: validator,
    );
  }

  Widget _uploadPhotoCard() {
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 16.h),
      decoration: BoxDecoration(
        color: context.cardBackgroundColor,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        children: [
          // Upload header
          InkWell(
            focusNode: _fieldFocus['photo'],
            onTap: _captureImage,
            borderRadius: BorderRadius.circular(12.r),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 6.h),
              child: Row(
                children: [
                  Container(
                    width: 42.w,
                    height: 42.h,
                    decoration: BoxDecoration(
                      color: context.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(
                      Icons.camera_alt_outlined,
                      color: context.primaryColor,
                      size: 22.sp,
                    ),
                  ),

                  SizedBox(width: 14.w),

                  Expanded(
                    child: Text(
                      'Upload Photo *',
                      style: AppTextStyles.cardTitle,
                    ),
                  ),

                  Icon(
                    Icons.chevron_right_rounded,
                    color: context.secondaryTextColor,
                    size: 28.sp,
                  ),
                ],
              ),
            ),
          ),

          // Image capture area
          InkWell(
            onTap: _captureImage,
            borderRadius: BorderRadius.circular(16.r),
            child: Container(
              height: 200.h,
              width: double.infinity,
              decoration: BoxDecoration(
                color: context.appTheme.inputBackground,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: context.borderColor),
              ),
              child: _uploadedImage == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.image_outlined,
                          size: 52.sp,
                          color: context.secondaryTextColor,
                        ),
                        SizedBox(height: 14.h),
                        Text(
                          'Tap to capture image',
                          style: AppTextStyles.body.copyWith(
                            color: context.secondaryTextColor,
                          ),
                        ),
                      ],
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        // Captured image
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16.r),
                          child: Image.file(
                            _uploadedImage!,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),

                        // Delete button
                        Positioned(
                          top: 10.h,
                          right: 10.w,
                          child: GestureDetector(
                            onTap: () async {
                              await _deleteCurrentImage();
                            },
                            child: Container(
                              width: 40.w,
                              height: 40.w,
                              decoration: BoxDecoration(
                                color: context.appColors.error,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.delete_outline,
                                color: context.appColors.onError,
                                size: 22.sp,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }


 // ======================================================
// FUTURE DEALER BUTTON
// ======================================================

// Widget _buildFutureDealerButton() {
//   final bool disabled =
//       isLoading ||
//       _submissionCompleted ||
//       _voiceActive ||
//       _isScanningVisitingCard;

//   return OutlinedButton.icon(
//     onPressed: disabled
//         ? null
//         : _openVisitingCardScanner,

//     icon: _isScanningVisitingCard
//         ? SizedBox(
//             width: 15.w,
//             height: 15.w,
//             child: CircularProgressIndicator(
//               strokeWidth: 2,
//               color: context.appPrimary,
//             ),
//           )
//         : Icon(
//             Icons.document_scanner_outlined,
//             size: 17.sp,
//           ),

//     label: Text(
//       _isScanningVisitingCard
//           ? 'Scanning...'
//           : 'Scan Visiting Card',

//       style: TextStyle(
//         fontSize: 12.sp,
//         fontWeight: FontWeight.w600,
//       ),
//     ),

//     style: OutlinedButton.styleFrom(
//       foregroundColor: context.appPrimary,

//       backgroundColor: context.appPrimary.withValues(
//         alpha: 0.06,
//       ),

//       padding: EdgeInsets.symmetric(
//         horizontal: 12.w,
//         vertical: 7.h,
//       ),

//       minimumSize: Size(0, 34.h),

//       tapTargetSize: MaterialTapTargetSize.shrinkWrap,

//       side: BorderSide(
//         color: context.appPrimary.withValues(
//           alpha: 0.45,
//         ),
//       ),

//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(10.r),
//       ),
//     ),
//   );
// }


Widget _buildFutureDealerButton() {
  final bool disabled =
      isLoading ||
      _submissionCompleted ||
      _voiceActive ||
      _isScanningVisitingCard;

  return OutlinedButton.icon(
    onPressed: disabled
        ? null
        : _openVisitingCardScanner,

    icon: _isScanningVisitingCard
        ? SizedBox(
            width: 15.w,
            height: 15.w,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: context.appPrimary,
            ),
          )
        : Icon(
            Icons.document_scanner_outlined,
            size: 17.sp,
          ),

    label: Text(
      _isScanningVisitingCard
          ? 'Scanning...'
          : 'Scan Visiting Card',

      style: TextStyle(
        fontSize: 12.sp,
        fontWeight: FontWeight.w600,
      ),
    ),

    style: OutlinedButton.styleFrom(
      foregroundColor: context.appPrimary,

      backgroundColor: context.appPrimary.withValues(
        alpha: 0.06,
      ),

      padding: EdgeInsets.symmetric(
        horizontal: 12.w,
        vertical: 7.h,
      ),

      minimumSize: Size(0, 34.h),

      tapTargetSize:
          MaterialTapTargetSize.shrinkWrap,

      side: BorderSide(
        color: context.appPrimary.withValues(
          alpha: 0.45,
        ),
      ),

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10.r),
      ),
    ),
  );
}



// ======================================================
// OPEN VISITING CARD SCANNER
// ======================================================

// Future<void> _openVisitingCardScanner() async {
//   if (!mounted ||
//       _disposed ||
//       isLoading ||
//       _submissionCompleted ||
//       _voiceActive ||
//       _isScanningVisitingCard) {
//     return;
//   }

//   FocusScope.of(context).unfocus();

//   setState(() {
//     _isScanningVisitingCard = true;
//   });

//   try {
//     debugPrint('================================');
//     debugPrint('OPENING VISITING CARD SCANNER');
//     debugPrint('================================');

//     // Open visiting card scanner page.
//     final result =
//         await context.pushNamed<VisitingCardEntity>(
//       'scanVisitinCard',
//     );

//     if (!mounted || _disposed || result == null) {
//       return;
//     }

//     // Automatically fill dealer registration form.
//     _fillVisitingCardDetails(result);

//   } catch (e, stackTrace) {
//     debugPrint('VISITING CARD ERROR: $e');
//     debugPrint('$stackTrace');

//     if (!mounted || _disposed) return;

//     _showMessage(
//       'Unable to open visiting card scanner.',
//     );

//   } finally {
//     if (mounted && !_disposed) {
//       setState(() {
//         _isScanningVisitingCard = false;
//       });
//     }
//   }
// }



// ======================================================
// OPEN VISITING CARD SCANNER
// ======================================================

Future<void> _openVisitingCardScanner() async {

  // ==============================================
  // VALIDATE BUTTON ACCESS
  // ==============================================

  if (!mounted ||
      _disposed ||
      !_showFutureDealerButton ||
      isLoading ||
      _submissionCompleted ||
      _voiceActive ||
      _isScanningVisitingCard) {
    return;
  }

  FocusScope.of(context).unfocus();

  setState(() {
    _isScanningVisitingCard = true;
  });

  try {
    debugPrint('================================');

    debugPrint('OPENING VISITING CARD SCANNER');

    debugPrint('================================');

    // ============================================
    // OPEN EXISTING SCANNER PAGE
    // ============================================

    final result =
        await context.pushNamed<VisitingCardEntity>(
      'scanVisitinCard',
    );

    if (!mounted ||
        _disposed ||
        result == null) {
      return;
    }

    // ============================================
    // AUTO FILL DEALER REGISTRATION FORM
    // ============================================

    _fillVisitingCardDetails(result);

  } catch (e, stackTrace) {

    debugPrint('VISITING CARD ERROR: $e');

    debugPrint('$stackTrace');

    if (!mounted || _disposed) return;

    _showMessage(
      'Unable to open visiting card scanner.',
    );

  } finally {

    if (mounted && !_disposed) {
      setState(() {
        _isScanningVisitingCard = false;
      });
    }
  }
}




// ======================================================
// AUTO FILL DEALER REGISTRATION FORM
// ======================================================

void _fillVisitingCardDetails(
  VisitingCardEntity card,
) {
  if (!mounted || _disposed) return;

  void setField(
    TextEditingController controller,
    String value,
  ) {
    if (value.trim().isNotEmpty) {
      controller.text = value.trim();
    }
  }

  setState(() {

    setField(
      shopNameController,
      card.shopName,
    );

    setField(
      ownerNameController,
      card.ownerName,
    );

    setField(
      mobileController,
      _normalizeCardMobile(card.mobileNo),
    );

    setField(
      alternateMobileController,
      _normalizeCardMobile(card.alternateMobileNo),
    );

    setField(
      gstController,
      card.gstNo.toUpperCase(),
    );

    setField(
      emailController,
      card.email,
    );

    setField(
      addressController,
      card.address,
    );
  });

  _showMessage(
    card.address.trim().isEmpty
        ? 'Card details applied. Check the Address field against the card.'
        : 'Visiting card details applied successfully.',
  );
}

String _normalizeCardMobile(String value) {
  final digits = value.replaceAll(
    RegExp(r'\D'),
    '',
  );

  final normalized = digits.replaceFirst(
    RegExp(r'^(?:91|0)(?=\d{10}$)'),
    '',
  );

  return RegExp(r'^\d{10}$').hasMatch(normalized)
      ? normalized
      : '';
}

  void _fillFutureDealer(FutureDealerEntity dealer) {
    final phone = dealer.mobileNo.trim().isEmpty
        ? dealer.internationalMobileNo
        : dealer.mobileNo;
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final localPhone = digits.replaceFirst(RegExp(r'^(?:0|91)(?=\d{10}$)'), '');

    shopNameController.text = dealer.shopName.trim();
    mobileController.text = localPhone;
    addressController.text = dealer.address.trim();
  }

  Future<void> _deleteCurrentImage() async {
    final File? image = _uploadedImage;

    if (image == null) return;

    try {
      if (await image.exists()) {
        final String path = image.path;

        await image.delete();

        debugPrint('TEMP IMAGE DELETED: $path');
      }
    } catch (e) {
      debugPrint('TEMP IMAGE DELETE ERROR: $e');
    }

    if (mounted) {
      setState(() {
        _uploadedImage = null;
      });
    }
  }

  Future<void> _clearCapturedImage() async {
    final File? image = _uploadedImage;

    if (image == null) {
      return;
    }

    try {
      if (await image.exists()) {
        final String path = image.path;

        await image.delete();

        debugPrint('TEMP IMAGE DELETED AFTER SUCCESS: $path');
      }
    } catch (e) {
      debugPrint('TEMP IMAGE DELETE ERROR: $e');
    }

    if (!mounted) return;

    setState(() {
      _uploadedImage = null;
    });
  }
}
