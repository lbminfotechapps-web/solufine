import 'package:solufine/core/router/app_router.dart';
import 'package:solufine/core/secure_storage/secure_storage.dart';
import 'package:solufine/core/utility/appdialog.dart';
import 'package:solufine/core/utility/device_info_util.dart';
import 'package:solufine/core/utility/location_util.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';
import 'package:solufine/core/utility/widgets/custom_textformfield.dart';
import 'package:solufine/features/home/doman/home_entity/punch_stat_entity.dart';
import 'package:solufine/features/home/doman/home_entity/vehicle_type_entity.dart';
import 'package:solufine/features/home/presentation/quick_aceess_bloc/quick_access_event.dart';
import 'package:solufine/features/home/presentation/quick_aceess_bloc/quick_access_state.dart';
import 'package:solufine/features/home/presentation/quick_aceess_bloc/quick_acess_bloc.dart';

import 'package:flutter/material.dart';
import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'package:solufine/core/theme/typography/app_text_styles.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:characters/characters.dart';
import 'dart:async';

// NEW: Web platform detection
import 'package:flutter/foundation.dart';

class LastForceOutScreen extends StatefulWidget {
  final PunchStatEntity? punchStat;

  const LastForceOutScreen(this.punchStat, {super.key});

  @override
  State<LastForceOutScreen> createState() => _LastForceOutScreenState();
}

class _LastForceOutScreenState extends State<LastForceOutScreen> {
  // ===========================================================================
  // FORM
  // ===========================================================================

  final _formKey = GlobalKey<FormState>();

  // ===========================================================================
  // CONTROLLERS
  // ===========================================================================

  final TextEditingController dateController = TextEditingController();

  final TextEditingController lastTimeController = TextEditingController();

  final TextEditingController newTimeController = TextEditingController();

  final TextEditingController openingKmController = TextEditingController();

  final TextEditingController closingKmController = TextEditingController();

  final TextEditingController remarkController = TextEditingController();

  // ===========================================================================
  // STATE
  // ===========================================================================

  bool isLoading = false;

  bool _submissionSent = false;
  bool _submittedSuccessfully = false;

  String? closingKmError;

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
  static const Duration _silenceDuration = Duration(seconds: 2);
  static const double _speechThreshold = 3.0;

  static const int _descriptionLimit = 1000;

  // final Map<String, String> _languages = {
  //   'en_IN': 'English',
  //   'hi_IN': 'हिंदी',
  //   'mr_IN': 'मराठी',
  // };

  final Map<String, String> _languages = {'en_IN': 'English'};

  //bool get _voiceActive =>_isListening || _speechBusy || _speech.isListening;
  bool get _voiceActive =>
      _isListening || _speechBusy || _isStoppingSpeech || _speech.isListening;

  //=====================================================

  // ===========================================================================
  // INIT
  // ===========================================================================

  @override
  void initState() {
    super.initState();

    dateController.text = _formatDate(widget.punchStat?.date.trim() ?? '');

    lastTimeController.text = widget.punchStat?.time.trim() ?? '';

    openingKmController.text = widget.punchStat?.startingKm.trim() ?? '';
    _loadVehicleTypes();
  }

  // Future<void> _loadVehicleTypes() async {
  //   debugPrint('Last force-out punch date: ${widget.punchStat?.date}');
  //   debugPrint(
  //     'Vehicle request date: '
  //     '${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
  //   );
  //   final userData = await SecureStorage.instance.getUserData();
  //   final userId = int.tryParse(userData?['user_id']?.toString() ?? '');
  //   if (!mounted || userId == null) return;
  //   context.read<QuickAcessBloc>().add(
  //     VehicleTypeEvent(userId, DateFormat('yyyy-MM-dd').format(DateTime.now())),
  //   );
  // }

   // ===========================================================================
// UPDATED: LOAD VEHICLE FOR PREVIOUS PUNCH DATE
// ===========================================================================

Future<void> _loadVehicleTypes() async {
  try {
    final userData =
        await SecureStorage.instance.getUserData();

    if (!mounted) return;

    final userId = int.tryParse(
      userData?['user_id']?.toString() ?? '',
    );

    if (userId == null || userId <= 0) {
      return;
    }

    final punchDate = DateFormat('dd-MM-yyyy').parseStrict(
      dateController.text.trim(),
    );

    final apiDate = DateFormat('yyyy-MM-dd').format(
      punchDate,
    );

    debugPrint('======================================');
    debugPrint('VEHICLE API DATE: $apiDate');
    debugPrint('IS WEB: $kIsWeb');
    debugPrint('======================================');

    context.read<QuickAcessBloc>().add(
      VehicleTypeEvent(
        userId,
        apiDate,
      ),
    );

  } catch (e, stackTrace) {
    debugPrint('VEHICLE LOAD ERROR: $e');
    debugPrint('STACK TRACE: $stackTrace');
  Future<void> _loadVehicleTypes() async {
    final userData = await SecureStorage.instance.getUserData();

    final userId = int.tryParse(userData?['user_id']?.toString() ?? '');

    if (!mounted) return;

    if (userId == null) {
      debugPrint('Last Force Out: user ID is not available');
      return;
    }

    // Date of the pending punch, for example: 2026-12-04.
    final punchDate = widget.punchStat?.date.trim() ?? '';

    // Validate the expected API format instead of silently using today's date.
    DateTime parsedDate;

    try {
      parsedDate = DateFormat('yyyy-MM-dd').parseStrict(punchDate);
    } catch (_) {
      debugPrint(
        'Last Force Out: invalid punch date: "$punchDate". '
        'Expected yyyy-MM-dd.',
      );
      return;
    }

    final requestDate = DateFormat('yyyy-MM-dd').format(parsedDate);

    debugPrint('========== LAST FORCE OUT VEHICLE REQUEST ==========');
    debugPrint('User ID: $userId');
    debugPrint('Punch date: $punchDate');
    debugPrint('Vehicle request lastDate: $requestDate');
    debugPrint('====================================================');

    context.read<QuickAcessBloc>().add(VehicleTypeEvent(userId, requestDate));
  }
}



  // VehicleTypeEntity? _getMatchedVehicle(QuickAccessState state) {
  //   for (final vehicle in state.vehicleList) {
  //     if (vehicle.vehicleTypeId.isNotEmpty &&
  //         vehicle.vehicleTypeId != '0' &&
  //         vehicle.vehicleTypeId == vehicle.vehicleTypeIdValue) {
  //       return vehicle;
  //     }
  //   }
  //   return null;
  // }


  // UPDATED: Vehicle matching with detailed debugging

VehicleTypeEntity? _getMatchedVehicle(QuickAccessState state) {
  debugPrint('======================================');
  debugPrint('TOTAL VEHICLES: ${state.vehicleList.length}');

  for (final vehicle in state.vehicleList) {
    final vehicleId = vehicle.vehicleTypeId.trim();
    final selectedVehicleId = vehicle.vehicleTypeIdValue.trim();

    debugPrint('VEHICLE ID: $vehicleId');
    debugPrint('SELECTED VEHICLE ID: $selectedVehicleId');
    debugPrint('OPENING CLOSING KM: ${vehicle.openingClosingKm}');

    if (vehicleId.isNotEmpty &&
        vehicleId != '0' &&
        vehicleId == selectedVehicleId) {

      debugPrint('MATCHED VEHICLE FOUND: $vehicleId');

      return vehicle;
    }
  }

  debugPrint('NO MATCHING VEHICLE FOUND');
  debugPrint('======================================');

  return null;
}



  // bool _showKmFields(QuickAccessState state) {
  //   final vehicle = _getMatchedVehicle(state);
  //   final show = vehicle?.openingClosingKm != '0';
  //   debugPrint(
  //     'LastForceOut KM visibility: show=$show, '
  //     'matchedVehicleId=${vehicle?.vehicleTypeId}, '
  //     'vehicleTypeIdValue=${vehicle?.vehicleTypeIdValue}, '
  //     'openingClosingKm=${vehicle?.openingClosingKm}, '
  //     'vehicleCount=${state.vehicleList.length}',
  //   );
  //   return show;
  // }




// ===========================================================================
// UPDATED: KM VISIBILITY - MOBILE AND WEB
// ===========================================================================


bool _showKmFields(QuickAccessState state) {
  final vehicle = _getMatchedVehicle(state);

  // UPDATED: Preserve original behavior.
  if (vehicle == null) {
    debugPrint(
      'No matching vehicle. Displaying KM fields.',
    );

    return true;
  bool _showKmFields(QuickAccessState state) {
    final vehicle = _getMatchedVehicle(state);

    // Do not show the fields until a vehicle has been matched.
    final bool show = vehicle != null && vehicle.openingClosingKm.trim() != '0';

    debugPrint(
      'LastForceOut KM visibility: '
      'show=$show, '
      'matchedVehicleId=${vehicle?.vehicleTypeId}, '
      'vehicleTypeIdValue=${vehicle?.vehicleTypeIdValue}, '
      'openingClosingKm=${vehicle?.openingClosingKm}, '
      'vehicleCount=${state.vehicleList.length}',
    );

    return show;
  }
  // bool _showKmFields(QuickAccessState state) {
  //   final vehicle = _getMatchedVehicle(state);
  //   final show = vehicle?.openingClosingKm != '0';
  //   debugPrint(
  //     'LastForceOut KM visibility: show=$show, '
  //     'matchedVehicleId=${vehicle?.vehicleTypeId}, '
  //     'vehicleTypeIdValue=${vehicle?.vehicleTypeIdValue}, '
  //     'openingClosingKm=${vehicle?.openingClosingKm}, '
  //     'vehicleCount=${state.vehicleList.length}',
  //   );
  //   return show;
  // }

  final kmStatus = vehicle.openingClosingKm.trim();

  final show = kmStatus != '0';

  debugPrint(
    'LastForceOut KM visibility: show=$show, '
    'matchedVehicleId=${vehicle.vehicleTypeId}, '
    'vehicleTypeIdValue=${vehicle.vehicleTypeIdValue}, '
    'openingClosingKm=$kmStatus, '
    'vehicleCount=${state.vehicleList.length}',
  );

  return show;
}



  // ===========================================================================
  // DATE FORMAT
  // ===========================================================================

  String _formatDate(String value) {
    if (value.trim().isEmpty) {
      return '';
    }

    final date = DateTime.tryParse(value.trim());

    if (date != null) {
      return DateFormat('dd-MM-yyyy').format(date);
    }

    try {
      final parsedDate = DateFormat('dd-MM-yyyy').parseStrict(value.trim());

      return DateFormat('dd-MM-yyyy').format(parsedDate);
    } catch (_) {
      return value;
    }
  }

  // ===========================================================================
  // SELECT NEW TIME
  // ===========================================================================

  Future<void> _selectNewTime() async {
    final lastTime = _parseTime(lastTimeController.text);

    final initialTime = lastTime != null
        ? TimeOfDay(hour: lastTime.hour, minute: lastTime.minute)
        : TimeOfDay.now();

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );

    if (!mounted || selectedTime == null) {
      return;
    }

    final now = DateTime.now();

    final selectedDateTime = DateTime(
      now.year,
      now.month,
      now.day,
      selectedTime.hour,
      selectedTime.minute,
      0,
    );

    newTimeController.text = DateFormat('hh:mm a').format(selectedDateTime);

    _formKey.currentState?.validate();

    setState(() {});
  }

  // ===========================================================================
  // SUBMIT
  // ===========================================================================

//   Future<void> _submitPunch() async {
//     if (isLoading || _submittedSuccessfully) {
//       return;
//     }

//     if (!_formKey.currentState!.validate()) {
//       return;
//     }

//     // -------------------------------------------------------------------------
//     // MANUAL CLOSING KM VALIDATION
//     // -------------------------------------------------------------------------

//     final kmError = _showKmFields(context.read<QuickAcessBloc>().state)
//         ? _validateKm(closingKmController.text, 'Closing KM')
//         : null;
    final vehicleState = context.read<QuickAcessBloc>().state;
    final matchedVehicle = _getMatchedVehicle(vehicleState);

    if (matchedVehicle == null) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vehicle details are not available. Please try again.'),
        ),
      );

      return;
    }

    final bool requiresKm = matchedVehicle.openingClosingKm.trim() != '0';

    final String? kmError = requiresKm
        ? _validateKm(closingKmController.text, 'Closing KM')
        : null;

//     if (kmError != null) {
//       setState(() {
//         closingKmError = kmError;
//       });

//       return;
//     }

//     // -------------------------------------------------------------------------
//     // USER
//     // -------------------------------------------------------------------------
    // if (kmError != null) {
    //   setState(() {
    //     closingKmError = kmError;
    //   });

    //   return;
    // }

    // -------------------------------------------------------------------------
    // USER
    // -------------------------------------------------------------------------

//     final userData = await SecureStorage.instance.getUserData();

//     final userId = int.tryParse(userData?['user_id']?.toString() ?? '');

//     if (userId == null) {
//       if (!mounted) {
//         return;
//       }

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             'User information not found',
//             style: AppTextStyles.body,
//           ),
//         ),
//       );

//       return;
//     }

//     setState(() {
//       isLoading = true;
//       _submissionSent = true;
//     });

//     // -------------------------------------------------------------------------
//     // DISPLAY DATE -> API DATE
//     // -------------------------------------------------------------------------

//     String apiDate = '';

//     try {
//       final displayDate = DateFormat(
//         'dd-MM-yyyy',
//       ).parseStrict(dateController.text.trim());

//       apiDate = DateFormat('yyyy-MM-dd').format(displayDate);
//     } catch (e) {
//       apiDate = dateController.text.trim();
//     }

//     debugPrint('DISPLAY DATE : ${dateController.text}');

//     debugPrint('API DATE     : $apiDate');

//     try {
//       // // -----------------------------------------------------------------------
//       // // BATTERY
//       // // -----------------------------------------------------------------------

//       // final batteryInfo = await DeviceInfoUtil.instance.getBatteryInfo();

//       // // -----------------------------------------------------------------------
//       // // NETWORK
//       // // -----------------------------------------------------------------------

//      //  final networkInfo = await DeviceInfoUtil.instance.getNetworkInfo();

// // NEW START: Platform-specific device information

// String batteryInfo = '';
// String networkInfo = '';

// if (kIsWeb) {
//   // Native device information may not be available.
//   try {
//     batteryInfo =
//         await DeviceInfoUtil.instance.getBatteryInfo();
//   } catch (e) {
//     debugPrint('WEB BATTERY INFO ERROR: $e');
//   }

//   try {
//     networkInfo =
//         await DeviceInfoUtil.instance.getNetworkInfo();
//   } catch (e) {
//     debugPrint('WEB NETWORK INFO ERROR: $e');
//   }
// } else {
//   // EXISTING ANDROID / IOS FUNCTIONALITY
//   batteryInfo =
//       await DeviceInfoUtil.instance.getBatteryInfo();

//   networkInfo =
//       await DeviceInfoUtil.instance.getNetworkInfo();
// }

// // NEW END


  
//       // -----------------------------------------------------------------------
//       // LOCATION
//       // -----------------------------------------------------------------------

//       final position = await LocationUtil.instance.getCurrentLocation();

//       String latitude = '';
//       String longitude = '';
//       String address = '';

//       if (position != null) {
//         latitude = position.latitude.toString();

//         longitude = position.longitude.toString();

//         address = await LocationUtil.instance.getAddress(
//           position.latitude,
//           position.longitude,
//         );
//       }

//       if (!mounted) {
//         return;
//       }

//       // -----------------------------------------------------------------------
//       // API EVENT
//       // -----------------------------------------------------------------------

//       context.read<QuickAcessBloc>().add(
//         PunchInOutDetailsAddEvent(
//           userId: userId,

//           inOutStatus: '2',

//           differenceByAndroid: '0.0',

//           locationHistoryString: '',

//           batteryInfo: batteryInfo,

//           networkInfo: networkInfo,

//           latitude: latitude,

//           longitude: longitude,

//           networkLatitude: latitude,

//           networkLongitude: longitude,

//           gpsLatitude: latitude,

//           gpsLongitude: longitude,

//           geoAddress: address,

//           pinRemark: remarkController.text.trim(),

//           startingClosingKmAmount: closingKmController.text.trim(),

//           vehicleTypeId: '',

//           route: '',

//           activityId: '26',

//           isForceOutPunch: true,

//           date: apiDate,

//           newTime: newTimeController.text.trim(),
//         ),
//       );
//     } catch (e) {
//       if (!mounted) {
//         return;
//       }

//       setState(() {
//         isLoading = false;
//         _submissionSent = false;
//       });

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Something went wrong: $e', style: AppTextStyles.body),
//         ),
//       );
//     }
//   }




   
// ===========================================================================
// SUBMIT - MOBILE AND WEB COMPATIBLE
// ===========================================================================


// ===========================================================================
// SUBMIT - MOBILE AND WEB COMPATIBLE
// ===========================================================================

Future<void> _submitPunch() async {
  @override
  void dispose() {
    dateController.dispose();
    lastTimeController.dispose();
    newTimeController.dispose();
    openingKmController.dispose();
    closingKmController.dispose();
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

  // -------------------------------------------------------------------------
  // PREVENT DUPLICATE SUBMISSION
  // -------------------------------------------------------------------------

  if (isLoading || _submittedSuccessfully || _voiceActive) {
    return;
  }

  // -------------------------------------------------------------------------
  // FORM VALIDATION
  // -------------------------------------------------------------------------

  if (_formKey.currentState?.validate() != true) {
    return;
  }

  // =======================================================================
  // UPDATED START: CLOSING KM VALIDATION
  // =======================================================================

  final vehicleState = context.read<QuickAcessBloc>().state;

  final bool showKmFields = _showKmFields(vehicleState);

  debugPrint('SHOW KM FIELDS: $showKmFields');

  final kmError = showKmFields
      ? _validateKm(
          closingKmController.text,
          'Closing KM',
        )
      : null;

  if (kmError != null) {
    setState(() {
      closingKmError = kmError;
    });

    return;
  }

  // =======================================================================
  // UPDATED END: CLOSING KM VALIDATION
  // =======================================================================

  setState(() {
    isLoading = true;
    _submissionSent = false;
    closingKmError = null;
  });

  String currentStep = 'USER INFORMATION';

  debugPrint('======================================');
  debugPrint('LAST FORCE OUT STARTED');
  debugPrint('IS WEB: $kIsWeb');
  debugPrint('======================================');

  try {

    // -----------------------------------------------------------------------
    // STEP 1: USER INFORMATION
    // -----------------------------------------------------------------------

    currentStep = 'USER INFORMATION';

    debugPrint('STEP 1: GET USER INFORMATION');

    final userData =
        await SecureStorage.instance.getUserData();

    if (!mounted) return;

    final userId = int.tryParse(
      userData?['user_id']?.toString() ?? '',
    );

    if (userId == null || userId <= 0) {
      throw Exception('User information not found');
    }

    debugPrint('USER INFORMATION RECEIVED');

    // -----------------------------------------------------------------------
    // STEP 2: DISPLAY DATE -> API DATE
    // -----------------------------------------------------------------------

    currentStep = 'DATE CONVERSION';

    String apiDate = '';

    try {
      final displayDate = DateFormat(
        'dd-MM-yyyy',
      ).parseStrict(dateController.text.trim());

      apiDate = DateFormat(
        'yyyy-MM-dd',
      ).format(displayDate);

    } catch (e) {
      apiDate = dateController.text.trim();
    }

    debugPrint('DISPLAY DATE: ${dateController.text}');
    debugPrint('API DATE: $apiDate');

    // =======================================================================
    // PLATFORM-SPECIFIC DEVICE INFORMATION
    // =======================================================================

    String batteryInfo = '';
    String networkInfo = '';

    if (kIsWeb) {

      // ---------------------------------------------------------------------
      // STEP 3: WEB BATTERY INFORMATION
      // ---------------------------------------------------------------------

      currentStep = 'WEB BATTERY INFORMATION';

      debugPrint('STEP 3: GET WEB BATTERY INFO');

      try {

        batteryInfo = await DeviceInfoUtil.instance
            .getBatteryInfo()
            .timeout(
              const Duration(seconds: 10),
            );

      } catch (e, stackTrace) {

        debugPrint('WEB BATTERY INFO ERROR: $e');
        debugPrint('BATTERY STACK TRACE: $stackTrace');

        batteryInfo = '';
      }

      if (!mounted) return;

      // ---------------------------------------------------------------------
      // STEP 4: WEB NETWORK INFORMATION
      // ---------------------------------------------------------------------

      currentStep = 'WEB NETWORK INFORMATION';

      debugPrint('STEP 4: GET WEB NETWORK INFO');

      try {

        networkInfo = await DeviceInfoUtil.instance
            .getNetworkInfo()
            .timeout(
              const Duration(seconds: 10),
            );

      } catch (e, stackTrace) {

        debugPrint('WEB NETWORK INFO ERROR: $e');
        debugPrint('NETWORK STACK TRACE: $stackTrace');

        networkInfo = '';
      }

    } else {

      // ---------------------------------------------------------------------
      // EXISTING MOBILE BATTERY INFORMATION
      // ---------------------------------------------------------------------

      currentStep = 'MOBILE BATTERY INFORMATION';

      debugPrint('STEP 3: GET MOBILE BATTERY INFO');

      batteryInfo =
          await DeviceInfoUtil.instance.getBatteryInfo();

      if (!mounted) return;

      // ---------------------------------------------------------------------
      // EXISTING MOBILE NETWORK INFORMATION
      // ---------------------------------------------------------------------

      currentStep = 'MOBILE NETWORK INFORMATION';

      debugPrint('STEP 4: GET MOBILE NETWORK INFO');

      networkInfo =
          await DeviceInfoUtil.instance.getNetworkInfo();
    }

    if (!mounted) return;

    // =======================================================================
    // STEP 5: WEB AND MOBILE LOCATION
    // =======================================================================

    currentStep = 'CURRENT LOCATION';

    debugPrint('STEP 5: GET CURRENT LOCATION');

    String latitude = '';
    String longitude = '';
    String address = '';

    final position = kIsWeb
        ? await LocationUtil.instance
            .getCurrentLocation()
            .timeout(
              const Duration(seconds: 45),
            )
        : await LocationUtil.instance.getCurrentLocation();

    if (!mounted) return;

    if (position != null) {

      latitude = position.latitude.toString();

      longitude = position.longitude.toString();

      debugPrint('LOCATION RECEIVED SUCCESSFULLY');

      // ---------------------------------------------------------------------
      // STEP 6: GET GEOGRAPHICAL ADDRESS
      // ---------------------------------------------------------------------

      currentStep = 'GEO ADDRESS';

      debugPrint('STEP 6: GET GEO ADDRESS');

      if (kIsWeb) {

        try {

          address = await LocationUtil.instance
              .getAddress(
                position.latitude,
                position.longitude,
              )
              .timeout(
                const Duration(seconds: 15),
              );

        } catch (e, stackTrace) {

          debugPrint('WEB GEO ADDRESS ERROR: $e');
          debugPrint('ADDRESS STACK TRACE: $stackTrace');

          address = '';
        }

      } else {

        // EXISTING MOBILE FUNCTIONALITY

        address = await LocationUtil.instance.getAddress(
          position.latitude,
          position.longitude,
        );
      }

    } else {

      debugPrint('LOCATION NOT AVAILABLE');

      if (kIsWeb) {

        throw Exception(
          'Unable to get Web location. '
          'Please allow browser location permission '
          'and use HTTPS or localhost.',
        );

      } else {

        // Preserve existing mobile null-location behavior.

        debugPrint('MOBILE LOCATION NOT AVAILABLE');
      }
    }

    if (!mounted) return;

    // =======================================================================
    // STEP 7: API EVENT SUBMISSION
    // =======================================================================

    currentStep = 'API EVENT SUBMISSION';

    debugPrint('STEP 7: SUBMIT LAST FORCE OUT API');

    debugPrint('======================================');
    debugPrint('IS WEB: $kIsWeb');
    debugPrint('SHOW KM FIELDS: $showKmFields');
    debugPrint('OPENING KM: ${openingKmController.text}');
    debugPrint('CLOSING KM: ${closingKmController.text}');
    debugPrint('BATTERY AVAILABLE: ${batteryInfo.isNotEmpty}');
    debugPrint('NETWORK AVAILABLE: ${networkInfo.isNotEmpty}');
    debugPrint('LOCATION AVAILABLE: ${latitude.isNotEmpty}');
    debugPrint('ADDRESS AVAILABLE: ${address.isNotEmpty}');
    debugPrint('API DATE: $apiDate');
    debugPrint('NEW TIME: ${newTimeController.text}');
    debugPrint('======================================');

    // Mark submission only before dispatching the API event.

    setState(() {
      _submissionSent = true;
    });

    // =======================================================================
    // EXISTING API EVENT - PARAMETERS RETAINED
    // =======================================================================

    context.read<QuickAcessBloc>().add(
      PunchInOutDetailsAddEvent(

        userId: userId,

        inOutStatus: '2',

        differenceByAndroid: '0.0',

        locationHistoryString: '',

        batteryInfo: batteryInfo,

        networkInfo: networkInfo,

        latitude: latitude,

        longitude: longitude,

        networkLatitude: latitude,

        networkLongitude: longitude,

        gpsLatitude: latitude,

        gpsLongitude: longitude,

        geoAddress: address,

        pinRemark: remarkController.text.trim(),

        startingClosingKmAmount:
            closingKmController.text.trim(),

        vehicleTypeId: '',

        route: '',

        activityId: '26',

        isForceOutPunch: true,

        date: apiDate,

        newTime: newTimeController.text.trim(),
      ),
    );

    debugPrint('LAST FORCE OUT EVENT DISPATCHED');

    // Existing BlocConsumer listener will handle
    // API success or failure and stop loading.

  // =======================================================================
  // COMPLETE ERROR HANDLING
  // =======================================================================

  } catch (e, stackTrace) {

    debugPrint('======================================');
    debugPrint('LAST FORCE OUT ERROR');
    debugPrint('FAILED STEP: $currentStep');
    debugPrint('IS WEB: $kIsWeb');
    debugPrint('ERROR: $e');
    debugPrint('STACK TRACE: $stackTrace');
    debugPrint('======================================');

    if (!mounted) return;

    setState(() {
      isLoading = false;
      _submissionSent = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Something went wrong: $e',
          style: AppTextStyles.body,
        ),
      ),
    );
  }
}



  // ===========================================================================
  // DISPOSE
  // ===========================================================================

  // @override
  // void dispose() {
  //   dateController.dispose();

  //   lastTimeController.dispose();

  //   newTimeController.dispose();

  //   openingKmController.dispose();

  //   closingKmController.dispose();

  //   remarkController.dispose();

  //   super.dispose();
  // }


    @override
    void dispose() {
     dateController.dispose();
    lastTimeController.dispose();
    newTimeController.dispose();
    openingKmController.dispose();
    closingKmController.dispose();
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
  // =====================================================
  // INITIALIZE SPEECH RECOGNITION
  // =====================================================

  Future<bool> _initializeSpeech() async {
    if (_speechEnabled) return true;

    try {
      _speechEnabled = await _speech.initialize(
        debugLogging: true,

        options: [stt.SpeechToText.androidNoBluetooth],

        onStatus: (status) {
          debugPrint('SPEECH STATUS: $status');

          if (!mounted || _disposed) return;

          if (status == 'listening') {
            setState(() {
              _isListening = true;
            });
          } else if (status == 'done' || status == 'notListening') {
            _silenceTimer?.cancel();

            setState(() {
              _isListening = false;
            });

            debugPrint('LISTENING COMPLETED');
          }
        },

        onError: (error) {
          _silenceTimer?.cancel();

          debugPrint('SPEECH ERROR: ${error.errorMsg}');

          if (!mounted || _disposed) return;

          setState(() {
            _isListening = false;
            _hasSpoken = false;
          });

          // Keep your existing switch error handling.

          switch (error.errorMsg) {
            case 'error_no_match':
              _showMessage('No speech recognized. Please try again.');
              break;

            case 'error_speech_timeout':
              _showMessage('No voice detected. Please try again.');
              break;

            case 'error_permission':
            case 'error_insufficient_permissions':
              _showMessage('Please allow microphone permission.');
              break;

            case 'error_network':
            case 'error_network_timeout':
              _showMessage('Please check your internet connection.');
              break;

            case 'error_language_not_supported':
            case 'error_language_unavailable':
              _showMessage('Selected language is not available.');
              break;

            default:
              _showMessage('Voice recognition error: ${error.errorMsg}');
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
        _showMessage('Unable to initialize voice recognition.');
      }

      return false;
    }
  }

  // =====================================================
  // GET SUPPORTED LANGUAGE
  // =====================================================

  Future<String> _getSpeechLocale() async {
    final requestedLocale = _selectedLanguage.replaceAll('_', '-');

    try {
      final locales = await _speech.locales();

      debugPrint('====== AVAILABLE LANGUAGES ======');

      for (final locale in locales) {
        debugPrint('${locale.name}: ${locale.localeId}');
      }

      debugPrint('=================================');

      // Check if selected language is available.
      for (final locale in locales) {
        final availableLocale = locale.localeId.replaceAll('_', '-');

        if (availableLocale.toLowerCase() == requestedLocale.toLowerCase()) {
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

    if (_voiceActive || _disposed || !mounted || isLoading) {
      return;
    }

    if (remarkController.text.characters.length >= _descriptionLimit) {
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

      _previousDescription = remarkController.text.trim();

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
          if (!mounted || _disposed || session != _voiceSession) {
            return;
          }

          final recognizedWords = result.recognizedWords.trim();

          if (recognizedWords.isEmpty) return;

          _hasSpoken = true;

          // Restart timer only for changed speech results.
          if (_lastRecognizedWords != recognizedWords) {
            _lastRecognizedWords = recognizedWords;

            _restartSilenceTimer(session);
          }

          String updatedText = _previousDescription.isEmpty
              ? recognizedWords
              : '$_previousDescription $recognizedWords';

          // Maintain maximum 1000 characters.
          if (updatedText.characters.length > _descriptionLimit) {
            updatedText = updatedText.characters
                .take(_descriptionLimit)
                .toString();
          }

          // Update Description field.
          remarkController.value = TextEditingValue(
            text: updatedText,
            selection: TextSelection.collapsed(offset: updatedText.length),
          );

          debugPrint('SPEECH RESULT RECEIVED');

          // Stop when maximum character limit is reached.
          if (updatedText.characters.length >= _descriptionLimit) {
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

      _showMessage('Unable to start voice recognition.');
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
    if (_disposed || !mounted || _isStoppingSpeech) {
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
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),

              decoration: BoxDecoration(
                color: context.appPrimary.withValues(alpha: 0.06),

                borderRadius: BorderRadius.circular(10.r),

                border: Border.all(
                  color: context.appPrimary.withValues(alpha: 0.25),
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

          style: AppTextStyles.input.copyWith(color: context.appOnCard),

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

              borderSide: BorderSide(color: context.appBorder),
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13.r),

              borderSide: BorderSide(
                color: _isListening ? context.appPrimary : context.appBorder,
              ),
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13.r),

              borderSide: BorderSide(color: context.appPrimary, width: 1.2),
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
                    duration: const Duration(milliseconds: 250),

                    decoration: BoxDecoration(
                      shape: BoxShape.circle,

                      color: _isListening
                          ? Colors.red.withValues(alpha: 0.12)
                          : context.appPrimary.withValues(alpha: 0.10),

                      boxShadow: _isListening
                          ? [
                              BoxShadow(
                                color: Colors.red.withValues(alpha: 0.25),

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

            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),

            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.06),

              borderRadius: BorderRadius.circular(10.r),

              border: Border.all(color: Colors.red.withValues(alpha: 0.20)),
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

  // ===========================================================================
  // BUILD
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: CustomAppBar(
        title: 'Last Out Punch',
        showBackButton: true,
        onBackTap: () {
          context.go(AppRouter.home);
        },
      ),

      body: SafeArea(
        child: BlocConsumer<QuickAcessBloc, QuickAccessState>(
          // ===================================================================
          // LISTENER
          // ===================================================================
          listener: (context, state) {
            // ---------------------------------------------------------------
            // SUCCESS
            // ---------------------------------------------------------------

            if (state.quickAccessStatus ==
                    QuickAccessStatus.punchStatusSuccess &&
                _submissionSent) {
              setState(() {
                isLoading = false;
                _submissionSent = false;
                _submittedSuccessfully = true;
              });

              AppDialog.show(
                context: context,
                allowBack: false,
                type: DialogType.success,
                title: 'Last Punch Successful',
                message: 'Your Last punch has been submitted successfully.',
                buttonText: 'OK',
                onButtonPressed: () {
                  final router = GoRouter.of(context);
                  router.go(AppRouter.home);
                  router.push(AppRouter.addExpense);
                },
              );
            }

            // ---------------------------------------------------------------
            // FAILURE
            // ---------------------------------------------------------------

            if (state.quickAccessStatus == QuickAccessStatus.failure &&
                _submissionSent) {
              setState(() {
                isLoading = false;
                _submissionSent = false;
              });

              AppDialog.show(
                context: context,
                type: DialogType.error,
                title: 'Last Punch Failed',
                message: state.errorMessage ?? 'Unable to submit Last Punch.',
                buttonText: 'OK',
              );
            }
          },

          // ===================================================================
          // BUILDER
          // ===================================================================
          builder: (context, state) {
            final showKmFields = _showKmFields(state);
            return Form(
              key: _formKey,
              child: Column(
                children: [
                  // -----------------------------------------------------------
                  // SCROLL CONTENT
                  // -----------------------------------------------------------
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),

                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,

                      padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 14.h),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          // ---------------------------------------------------
                          // HEADER
                          // ---------------------------------------------------
                          _compactHeader(),

                          SizedBox(height: 14.h),

                          // ---------------------------------------------------
                          // PREVIOUS ACTIVITY
                          // ---------------------------------------------------
                          _sectionTitle(
                            icon: Icons.history_rounded,
                            title: 'Previous Activity',
                          ),

                          SizedBox(height: 8.h),

                          _contentCard(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,

                              children: [
                                Expanded(
                                  child: _modernTextField(
                                    controller: dateController,

                                    hintText: 'Date',

                                    icon: Icons.calendar_month_rounded,

                                    enabled: false,
                                  ),
                                ),

                                SizedBox(width: 10.w),

                                Expanded(
                                  child: _modernTextField(
                                    controller: lastTimeController,

                                    hintText: 'Last Time',

                                    icon: Icons.history_toggle_off_rounded,

                                    enabled: false,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: 14.h),

                          // ---------------------------------------------------
                          // FORCE OUT DETAILS
                          // ---------------------------------------------------
                          _sectionTitle(
                            icon: Icons.logout_rounded,
                            title: 'Force Out Details',
                          ),

                          SizedBox(height: 8.h),

                          _contentCard(
                            child: Column(
                              children: [
                                // ---------------------------------------------
                                // PUNCH OUT TIME
                                // ---------------------------------------------
                                _modernTextField(
                                  controller: newTimeController,

                                  hintText: 'Select Time',

                                  icon: Icons.access_time_filled_rounded,

                                  required: true,

                                  readOnly: true,

                                  validator: _validateNewTime,

                                  suffixIcon: Icons.schedule_rounded,

                                  onTap: _selectNewTime,
                                ),

                                SizedBox(height: 11.h),

                                // ---------------------------------------------
                                // KM ROW
                                // ---------------------------------------------
                                if (showKmFields)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,

                                    children: [
                                      Expanded(
                                        child: _modernKmField(
                                          controller: openingKmController,

                                          hintText: 'Opening KM',

                                          enabled: false,

                                          validator: (_) => null,
                                        ),
                                      ),

                                      SizedBox(width: 10.w),

                                      Expanded(
                                        child: _modernKmField(
                                          controller: closingKmController,

                                          hintText: 'Closing KM',

                                          enabled: true,

                                          required: true,

                                          validator: (value) {
                                            final error = _validateKm(
                                              value,
                                              'Closing KM',
                                            );

                                            WidgetsBinding.instance
                                                .addPostFrameCallback((_) {
                                                  if (mounted &&
                                                      closingKmError != error) {
                                                    setState(() {
                                                      closingKmError = error;
                                                    });
                                                  }
                                                });

                                            return null;
                                          },

                                          onChanged: (value) {
                                            setState(() {
                                              closingKmError = _validateKm(
                                                value,
                                                'Closing KM',
                                              );
                                            });
                                          },
                                        ),
                                      ),
                                    ],
                                  ),

                                // ---------------------------------------------
                                // CLOSING KM ERROR
                                // ---------------------------------------------
                                if (showKmFields && closingKmError != null) ...[
                                  SizedBox(height: 5.h),

                                  _errorMessage(closingKmError!),
                                ],

                                SizedBox(height: 11.h),

                                // ---------------------------------------------
                                // REMARK
                                // ---------------------------------------------
                                // _modernTextField(
                                //   controller: remarkController,

                                //   hintText: 'Enter Remark',

                                //   icon: Icons.edit_note_rounded,

                                //   maxLines: 2,
                                // ),

                                // REMARK WITH SPEECH TO TEXT
                                _buildRemarkCard(),
                              ],
                            ),
                          ),

                          SizedBox(height: 10.h),

                          // ---------------------------------------------------
                          // WARNING
                          // ---------------------------------------------------
                          _warningCard(),
                        ],
                      ),
                    ),
                  ),

                  // -----------------------------------------------------------
                  // FIXED BUTTON
                  // -----------------------------------------------------------
                  _bottomSubmitSection(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ===========================================================================
  // COMPACT HEADER
  // ===========================================================================

  Widget _compactHeader() {
    return Container(
      width: double.infinity,

      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),

      decoration: BoxDecoration(
        color: context.appPrimary,

        borderRadius: BorderRadius.circular(18.r),

        boxShadow: [
          BoxShadow(
            color: context.appPrimary.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),

      child: Stack(
        children: [
          Positioned(
            right: -25.w,
            top: -30.h,
            child: Container(
              width: 90.w,
              height: 90.w,
              decoration: BoxDecoration(
                color: context.appOnPrimary.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),

          Row(
            children: [
              // ---------------------------------------------------------------
              // ICON
              // ---------------------------------------------------------------
              Container(
                width: 45.w,
                height: 45.w,
                decoration: BoxDecoration(
                  color: context.appOnPrimary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13.r),
                ),
                child: Icon(
                  Icons.schedule_send_rounded,
                  color: context.appOnPrimary,
                  size: 22.sp,
                ),
              ),

              SizedBox(width: 11.w),

              // ---------------------------------------------------------------
              // TITLE
              // ---------------------------------------------------------------
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Last Force Out',
                      style: AppTextStyles.cardTitle.copyWith(
                        color: context.appOnPrimary,
                      ),
                    ),

                    SizedBox(height: 2.h),

                    Text(
                      'Complete your previous pending punch out',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        color: context.appOnPrimary.withValues(alpha: 0.80),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(width: 8.w),

              // ---------------------------------------------------------------
              // FORCE BADGE
              // ---------------------------------------------------------------
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: context.appOnPrimary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6.w,
                      height: 6.w,
                      decoration: BoxDecoration(
                        color: context.appOnPrimary.withValues(alpha: 0.8),
                        shape: BoxShape.circle,
                      ),
                    ),

                    SizedBox(width: 5.w),

                    Text(
                      'FORCE',
                      style: AppTextStyles.badge.copyWith(
                        color: context.appOnPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SECTION TITLE
  // ===========================================================================

  Widget _sectionTitle({required IconData icon, required String title}) {
    return Row(
      children: [
        Container(
          width: 30.w,
          height: 30.w,
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              context.appPrimary.withValues(alpha: 0.1),
              context.appCard,
            ),
            borderRadius: BorderRadius.circular(9.r),
          ),
          child: Icon(icon, color: context.appPrimary, size: 16.sp),
        ),

        SizedBox(width: 8.w),

        Text(
          title,
          style: AppTextStyles.cardTitle.copyWith(color: context.appOnCard),
        ),
      ],
    );
  }

  // ===========================================================================
  // CONTENT CARD
  // ===========================================================================

  Widget _contentCard({required Widget child}) {
    return Container(
      width: double.infinity,

      padding: EdgeInsets.all(11.w),

      decoration: BoxDecoration(
        color: context.appCard,

        borderRadius: BorderRadius.circular(16.r),

        border: Border.all(color: context.appBorder),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: child,
    );
  }

  // ===========================================================================
  // FIELD LABEL
  // ===========================================================================

  Widget _fieldLabel(String title, {bool required = false}) {
    return Padding(
      padding: EdgeInsets.only(left: 2.w),

      child: RichText(
        text: TextSpan(
          text: title,

          style: AppTextStyles.labelSmall.copyWith(color: context.appSubText),

          children: [
            if (required)
              TextSpan(
                text: ' *',
                style: AppTextStyles.labelSmall.copyWith(
                  color: context.appError,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // MODERN TEXT FIELD
  // ===========================================================================

  Widget _modernTextField({
    required TextEditingController controller,
    // required String title,
    required String hintText,
    required IconData icon,

    String? Function(String?)? validator,

    int maxLines = 1,

    bool enabled = true,

    bool readOnly = false,

    bool required = false,

    VoidCallback? onTap,

    IconData? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        // _fieldLabel(
        //   title,
        //   required: required,
        // ),
        SizedBox(height: 4.h),

        CustomTextFormField(
          controller: controller,
          hintText: hintText,
          labelText: hintText,
          prefixIcon: icon,
          maxLines: maxLines,
          enabled: enabled,
          readOnly: readOnly,
          onTap: onTap,
          suffixIcon: suffixIcon,
          validator: validator,
        ),
      ],
    );
  }

  // ===========================================================================
  // KM FIELD
  // ===========================================================================

  Widget _modernKmField({
    required TextEditingController controller,

    required String hintText,
    required bool enabled,
    required String? Function(String?) validator,

    bool required = false,

    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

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


  // ===========================================================================
  // BUILD
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: CustomAppBar(
        title: 'Last Out Punch',
        showBackButton: true,
        onBackTap: () {
          context.go(AppRouter.home);
        },
      ),

      body: SafeArea(
        child: BlocConsumer<QuickAcessBloc, QuickAccessState>(
          // ===================================================================
          // LISTENER
          // ===================================================================
          listener: (context, state) {


            // ---------------------------------------------------------------
            // SUCCESS
            // ---------------------------------------------------------------

            // if (state.quickAccessStatus ==
            //         QuickAccessStatus.punchStatusSuccess &&
            //     _submissionSent) {
            //   setState(() {
            //     isLoading = false;
            //     _submissionSent = false;
            //     _submittedSuccessfully = true;
            //   });

            //   AppDialog.show(
            //     context: context,
            //     allowBack: false,
            //     type: DialogType.success,
            //     title: 'Last Punch Successful',
            //     message: 'Your Last punch has been submitted successfully.',
            //     buttonText: 'OK',
            //     onButtonPressed: () {
            //       final router = GoRouter.of(context);
            //       router.go(AppRouter.home);
            //       router.push(AppRouter.addExpense);
            //     },
            //   );
            // }




            // ===================================================================
            // SUCCESS
            // ===================================================================

            if (state.quickAccessStatus ==
                    QuickAccessStatus.punchStatusSuccess &&
                _submissionSent) {

              // NEW START: SUCCESS LOGGING

              debugPrint('======================================');
              debugPrint('LAST FORCE OUT API SUCCESS');
              debugPrint('IS WEB: $kIsWeb');
              debugPrint('======================================');

                // NEW END

                setState(() {
                  isLoading = false;
                  _submissionSent = false;
                  _submittedSuccessfully = true;
                });

                AppDialog.show(
                  context: context,
                  allowBack: false,
                  type: DialogType.success,
                  title: 'Last Punch Successful',

                  message:
                      'Your Last punch has been submitted successfully.',

                  buttonText: 'OK',

                  onButtonPressed: () {

                    final router = GoRouter.of(context);

                    router.go(AppRouter.home);

                    router.push(AppRouter.addExpense);
                  },
                );
              }




            // // ---------------------------------------------------------------
            // // FAILURE
            // // ---------------------------------------------------------------

            // if (state.quickAccessStatus == QuickAccessStatus.failure &&
            //     _submissionSent) {
            //   setState(() {
            //     isLoading = false;
            //     _submissionSent = false;
            //   });

            //   AppDialog.show(
            //     context: context,
            //     type: DialogType.error,
            //     title: 'Last Punch Failed',
            //     message: state.errorMessage ?? 'Unable to submit Last Punch.',
            //     buttonText: 'OK',
            //   );
            // }


              // ===================================================================
              // FAILURE
              // ===================================================================

              if (state.quickAccessStatus == QuickAccessStatus.failure &&
                  _submissionSent) {

                // NEW START: API ERROR LOGGING

                debugPrint('======================================');
                debugPrint('LAST FORCE OUT API FAILED');
                debugPrint('IS WEB: $kIsWeb');
                debugPrint('API ERROR: ${state.errorMessage}');
                debugPrint('======================================');

                // NEW END

                setState(() {
                  isLoading = false;
                  _submissionSent = false;
                });

                AppDialog.show(
                  context: context,
                  type: DialogType.error,
                  title: 'Last Punch Failed',

                  message: state.errorMessage ??
                      'Unable to submit Last Punch.',

                  buttonText: 'OK',
                );
              }




          },

          // ===================================================================
          // BUILDER
          // ===================================================================
          builder: (context, state) {
            final showKmFields = _showKmFields(state);
            return Form(
              key: _formKey,
              child: Column(
                children: [
                  // -----------------------------------------------------------
                  // SCROLL CONTENT
                  // -----------------------------------------------------------
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),

                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,

                      padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 14.h),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          // ---------------------------------------------------
                          // HEADER
                          // ---------------------------------------------------
                          _compactHeader(),

                          SizedBox(height: 14.h),

                          // ---------------------------------------------------
                          // PREVIOUS ACTIVITY
                          // ---------------------------------------------------
                          _sectionTitle(
                            icon: Icons.history_rounded,
                            title: 'Previous Activity',
                          ),

                          SizedBox(height: 8.h),

                          _contentCard(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,

                              children: [
                                Expanded(
                                  child: _modernTextField(
                                    controller: dateController,

                                    hintText: 'Date',

                                    icon: Icons.calendar_month_rounded,

                                    enabled: false,
                                  ),
                                ),

                                SizedBox(width: 10.w),

                                Expanded(
                                  child: _modernTextField(
                                    controller: lastTimeController,

                                    hintText: 'Last Time',

                                    icon: Icons.history_toggle_off_rounded,

                                    enabled: false,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: 14.h),

                          // ---------------------------------------------------
                          // FORCE OUT DETAILS
                          // ---------------------------------------------------
                          _sectionTitle(
                            icon: Icons.logout_rounded,
                            title: 'Force Out Details',
                          ),

                          SizedBox(height: 8.h),

                          _contentCard(
                            child: Column(
                              children: [
                                // ---------------------------------------------
                                // PUNCH OUT TIME
                                // ---------------------------------------------
                                _modernTextField(
                                  controller: newTimeController,

                                  hintText: 'Select Time',

                                  icon: Icons.access_time_filled_rounded,

                                  required: true,

                                  readOnly: true,

                                  validator: _validateNewTime,

                                  suffixIcon: Icons.schedule_rounded,

                                  onTap: _selectNewTime,
                                ),

                                SizedBox(height: 11.h),

                                // ---------------------------------------------
                                // KM ROW
                                // ---------------------------------------------
                                if (showKmFields) Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,

                                  children: [
                                    Expanded(
                                      child: _modernKmField(
                                        controller: openingKmController,

                                        hintText: 'Opening KM',

                                        enabled: false,

                                        validator: (_) => null,
                                      ),
                                    ),

                                    SizedBox(width: 10.w),

                                    Expanded(
                                      child: _modernKmField(
                                        controller: closingKmController,

                                        hintText: 'Closing KM',

                                        enabled: true,

                                        required: true,

                                        validator: (value) {
                                          final error = _validateKm(
                                            value,
                                            'Closing KM',
                                          );

                                          WidgetsBinding.instance
                                              .addPostFrameCallback((_) {
                                                if (mounted &&
                                                    closingKmError != error) {
                                                  setState(() {
                                                    closingKmError = error;
                                                  });
                                                }
                                              });

                                          return null;
                                        },

                                        onChanged: (value) {
                                          setState(() {
                                            closingKmError = _validateKm(
                                              value,
                                              'Closing KM',
                                            );
                                          });
                                        },
                                      ),
                                    ),
                                  ],
                                ),

                                // ---------------------------------------------
                                // CLOSING KM ERROR
                                // ---------------------------------------------
                                if (showKmFields && closingKmError != null) ...[
                                  SizedBox(height: 5.h),

                                  _errorMessage(closingKmError!),
                                ],

                                SizedBox(height: 11.h),

                                // ---------------------------------------------
                                // REMARK
                                // ---------------------------------------------
                                // _modernTextField(
                                //   controller: remarkController,

                                //   hintText: 'Enter Remark',

                                //   icon: Icons.edit_note_rounded,

                                //   maxLines: 2,
                                // ),

                                // REMARK WITH SPEECH TO TEXT
                                _buildRemarkCard(),
                              ],
                            ),
                          ),

                          SizedBox(height: 10.h),

                          // ---------------------------------------------------
                          // WARNING
                          // ---------------------------------------------------
                          _warningCard(),
                        ],
                      ),
                    ),
                  ),

                  // -----------------------------------------------------------
                  // FIXED BUTTON
                  // -----------------------------------------------------------
                  _bottomSubmitSection(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ===========================================================================
  // COMPACT HEADER
  // ===========================================================================

  Widget _compactHeader() {
    return Container(
      width: double.infinity,

      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),

      decoration: BoxDecoration(
        color: context.appPrimary,

        borderRadius: BorderRadius.circular(18.r),

        boxShadow: [
          BoxShadow(
            color: context.appPrimary.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),

      child: Stack(
        children: [
          Positioned(
            right: -25.w,
            top: -30.h,
            child: Container(
              width: 90.w,
              height: 90.w,
              decoration: BoxDecoration(
                color: context.appOnPrimary.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),

          Row(
            children: [
              // ---------------------------------------------------------------
              // ICON
              // ---------------------------------------------------------------
              Container(
                width: 45.w,
                height: 45.w,
                decoration: BoxDecoration(
                  color: context.appOnPrimary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13.r),
                ),
                child: Icon(
                  Icons.schedule_send_rounded,
                  color: context.appOnPrimary,
                  size: 22.sp,
                ),
              ),

              SizedBox(width: 11.w),

              // ---------------------------------------------------------------
              // TITLE
              // ---------------------------------------------------------------
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Last Force Out',
                      style: AppTextStyles.cardTitle.copyWith(
                        color: context.appOnPrimary,
                      ),
                    ),

                    SizedBox(height: 2.h),

                    Text(
                      'Complete your previous pending punch out',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        color: context.appOnPrimary.withValues(alpha: 0.80),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(width: 8.w),

              // ---------------------------------------------------------------
              // FORCE BADGE
              // ---------------------------------------------------------------
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: context.appOnPrimary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6.w,
                      height: 6.w,
                      decoration: BoxDecoration(
                        color: context.appOnPrimary.withValues(alpha: 0.8),
                        shape: BoxShape.circle,
                      ),
                    ),

                    SizedBox(width: 5.w),

                    Text(
                      'FORCE',
                      style: AppTextStyles.badge.copyWith(
                        color: context.appOnPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SECTION TITLE
  // ===========================================================================

  Widget _sectionTitle({required IconData icon, required String title}) {
    return Row(
      children: [
        Container(
          width: 30.w,
          height: 30.w,
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              context.appPrimary.withValues(alpha: 0.1),
              context.appCard,
            ),
            borderRadius: BorderRadius.circular(9.r),
          ),
          child: Icon(icon, color: context.appPrimary, size: 16.sp),
        ),

        SizedBox(width: 8.w),

        Text(
          title,
          style: AppTextStyles.cardTitle.copyWith(color: context.appOnCard),
        ),
      ],
    );
  }

  // ===========================================================================
  // CONTENT CARD
  // ===========================================================================

  Widget _contentCard({required Widget child}) {
    return Container(
      width: double.infinity,

      padding: EdgeInsets.all(11.w),

      decoration: BoxDecoration(
        color: context.appCard,

        borderRadius: BorderRadius.circular(16.r),

        border: Border.all(color: context.appBorder),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: child,
    );
  }

  // ===========================================================================
  // FIELD LABEL
  // ===========================================================================

  Widget _fieldLabel(String title, {bool required = false}) {
    return Padding(
      padding: EdgeInsets.only(left: 2.w),

      child: RichText(
        text: TextSpan(
          text: title,

          style: AppTextStyles.labelSmall.copyWith(color: context.appSubText),

          children: [
            if (required)
              TextSpan(
                text: ' *',
                style: AppTextStyles.labelSmall.copyWith(
                  color: context.appError,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // MODERN TEXT FIELD
  // ===========================================================================

  Widget _modernTextField({
    required TextEditingController controller,
    // required String title,
    required String hintText,
    required IconData icon,

    String? Function(String?)? validator,

    int maxLines = 1,

    bool enabled = true,

    bool readOnly = false,

    bool required = false,

    VoidCallback? onTap,

    IconData? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        // _fieldLabel(
        //   title,
        //   required: required,
        // ),
        SizedBox(height: 4.h),

        CustomTextFormField(
          controller: controller,
          hintText: hintText,
          labelText: hintText,
          prefixIcon: icon,
          maxLines: maxLines,
          enabled: enabled,
          readOnly: readOnly,
          onTap: onTap,
          suffixIcon: suffixIcon,
          validator: validator,
        ),
      ],
    );
  }

  // ===========================================================================
  // KM FIELD
  // ===========================================================================

  Widget _modernKmField({
    required TextEditingController controller,

    required String hintText,
    required bool enabled,
    required String? Function(String?) validator,

    bool required = false,

    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        SizedBox(height: 4.h),

        CustomTextFormField(
          controller: controller,
          hintText: hintText,
          labelText: hintText,
          prefixIcon: Icons.speed_rounded,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          enabled: enabled,
          validator: enabled ? validator : null,
          onChanged: onChanged,
        ),
      ],
    );
  }

  // ===========================================================================
  // ERROR MESSAGE
  // ===========================================================================

  Widget _errorMessage(String message) {
    return Container(
      width: double.infinity,

      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 6.h),

      decoration: BoxDecoration(
        color: Color.alphaBlend(
          context.appError.withValues(alpha: 0.08),
          context.appCard,
        ),

        borderRadius: BorderRadius.circular(8.r),

        border: Border.all(color: context.appError.withValues(alpha: 0.25)),
      ),

      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: context.appError,
            size: 14.sp,
          ),

          SizedBox(width: 5.w),

          Expanded(
            child: Text(
              message,
              style: AppTextStyles.helperText.copyWith(color: context.appError),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // WARNING
  // ===========================================================================

  Widget _warningCard() {
    return Container(
      width: double.infinity,

      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),

      decoration: BoxDecoration(
        color: Color.alphaBlend(
          context.appWarning.withValues(alpha: 0.08),
          context.appCard,
        ),

        borderRadius: BorderRadius.circular(11.r),

        border: Border.all(color: context.appWarning.withValues(alpha: 0.25)),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,

        children: [
          Container(
            width: 28.w,
            height: 28.w,
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                context.appWarning.withValues(alpha: 0.15),
                context.appCard,
              ),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Icon(
              Icons.info_outline_rounded,
              color: context.appWarning,
              size: 16.sp,
            ),
          ),

          SizedBox(width: 8.w),

          Expanded(
            child: Text(
              'Punch out time cannot be earlier than your last activity time.',
              style: AppTextStyles.caption.copyWith(
                color: context.appOnCard,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // BOTTOM SUBMIT
  // ===========================================================================

  Widget _bottomSubmitSection() {
    return Container(
      padding: EdgeInsets.fromLTRB(14.w, 7.h, 14.w, 8.h),

      decoration: BoxDecoration(
        color: context.appCard,

        border: Border(top: BorderSide(color: context.appBorder)),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),

      child: SafeArea(
        top: false,

        child: SizedBox(
          width: double.infinity,
          height: 48.h,

          child: ElevatedButton(

            // onPressed: isLoading || _submittedSuccessfully
            //     ? null
            //     : _submitPunch,


            // UPDATED: Prevent submission during voice recording.

              onPressed: isLoading ||
                      _submittedSuccessfully ||
                      _voiceActive
                  ? null
                  : _submitPunch,


            style: ElevatedButton.styleFrom(
              elevation: 0,

              backgroundColor: context.appPrimary,

              disabledBackgroundColor: context.appPrimary.withValues(
                alpha: 0.60,
              ),

              foregroundColor: context.appOnPrimary,

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.r),
              ),

              padding: EdgeInsets.zero,
            ),

            child: isLoading
                ? SizedBox(
                    width: 20.w,
                    height: 20.w,

                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        context.appOnPrimary,
                      ),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,

                    children: [
                      Icon(Icons.fingerprint_rounded, size: 18.sp),

                      
                      SizedBox(width: 8.w),

                      Text(
                        'LAST FORCE OUT',
                        style: AppTextStyles.buttonSmall.copyWith(
                          letterSpacing: 0.3,
                        ),
                      ),

                    
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // NEW TIME VALIDATION
  // ===========================================================================

  String? _validateNewTime(String? value) {
    final newTime = _parseTime(value);

    final lastTime = _parseTime(lastTimeController.text);

    debugPrint('================================');

    debugPrint('LAST TIME RAW  : "${lastTimeController.text}"');

    debugPrint('NEW TIME RAW   : "${value ?? ''}"');

    debugPrint('LAST TIME PARSED: $lastTime');

    debugPrint('NEW TIME PARSED : $newTime');

    debugPrint('================================');

    if (newTime == null) {
      return 'Please select a valid time';
    }

    if (lastTime == null) {
      return 'Last time is not available';
    }

    final lastMinutes = lastTime.hour * 60 + lastTime.minute;

    final newMinutes = newTime.hour * 60 + newTime.minute;

    if (newMinutes < lastMinutes) {
      return 'Out-Punch time can not be less than last Activity time';
    }

    return null;
  }

  // ===========================================================================
  // PARSE TIME
  // ===========================================================================

  DateTime? _parseTime(String? value) {
    if (value == null) {
      return null;
    }

    final text = value.trim();

    if (text.isEmpty) {
      return null;
    }

    debugPrint('Parsing time: "$text"');

    // -------------------------------------------------------------------------
    // 12 HOUR WITH SECONDS
    // -------------------------------------------------------------------------

    try {
      return DateFormat('hh:mm:ss a').parseStrict(text);
    } catch (_) {}

    // -------------------------------------------------------------------------
    // 12 HOUR WITHOUT SECONDS
    // -------------------------------------------------------------------------

    try {
      return DateFormat('hh:mm a').parseStrict(text);
    } catch (_) {}

    // -------------------------------------------------------------------------
    // 24 HOUR WITH SECONDS
    // -------------------------------------------------------------------------

    try {
      return DateFormat('HH:mm:ss').parseStrict(text);
    } catch (_) {}

    // -------------------------------------------------------------------------
    // 24 HOUR WITHOUT SECONDS
    // -------------------------------------------------------------------------

    try {
      return DateFormat('HH:mm').parseStrict(text);
    } catch (_) {}

    debugPrint('Unable to parse time: "$text"');

    return null;
  }

  // ===========================================================================
  // KM VALIDATION
  // ===========================================================================

  String? _validateKm(String? value, String fieldName) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Please enter $fieldName';
    }

    final km = double.tryParse(text);

    if (km == null) {
      return 'Please enter a valid $fieldName';
    }

    final openingText = openingKmController.text.trim();

    final openingKm = double.tryParse(openingText);

    if (openingKm != null && km < openingKm) {
      return 'Closing KM cannot be less than Opening KM';
    }

    return null;
  }
}



