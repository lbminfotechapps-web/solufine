import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'package:solufine/core/theme/typography/app_text_styles.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:solufine/core/location_tracking/background_location_service.dart';
import 'package:solufine/core/router/app_router.dart';
import 'package:solufine/core/secure_storage/secure_storage.dart';
import 'package:solufine/core/utility/app_image_picker.dart';
import 'package:solufine/core/utility/appdialog.dart';
import 'package:solufine/core/utility/device_info_util.dart';
import 'package:solufine/core/utility/geo_image_stamp_new.dart';
import 'package:solufine/core/utility/image_compression.dart';
import 'package:solufine/core/utility/image_side_crop.dart';
import 'package:solufine/core/utility/location_util.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';
import 'package:solufine/core/utility/widgets/custom_textformfield.dart';

import 'package:solufine/features/home/doman/home_entity/punch_stat_entity.dart';
import 'package:solufine/features/home/doman/home_entity/vehicle_type_entity.dart';
import 'package:solufine/features/home/presentation/quick_aceess_bloc/quick_acess_bloc.dart';
import 'package:solufine/features/home/presentation/quick_aceess_bloc/quick_access_event.dart';
import 'package:solufine/features/home/presentation/quick_aceess_bloc/quick_access_state.dart';

import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:characters/characters.dart';
import 'dart:async';


// NEW: Web platform detection and Uint8List.
import 'package:flutter/foundation.dart';
// NEW: Cross-platform image picker.
import 'package:image_picker/image_picker.dart';
// NEW: Web image processor.
import 'package:solufine/core/utility/web_image_processor.dart';



class PunchScreen extends StatefulWidget {
  final PunchStatEntity? punchStat;

  const PunchScreen({super.key, this.punchStat});

  @override
  State<PunchScreen> createState() => _PunchScreenState();
}

class _PunchScreenState extends State<PunchScreen> {
  bool isLoading = false;
  bool _submissionSent = false;

  // NEW: Prevent duplicate punch after API success.
bool _submittedSuccessfully = false;

  final _formKey = GlobalKey<FormState>();

  // File? _uploadedImage;
  // // Image without GPS and date time for mobile preview
  // File? _previewImage;


    // =========================================================================
    // EXISTING: MOBILE IMAGES
    // =========================================================================

    File? _uploadedImage;
    File? _previewImage;

    // =========================================================================
    // NEW: WEB IMAGES
    // =========================================================================

    Uint8List? _webPreviewImage;
    Uint8List? _webUploadedImage;

    final ImagePicker _webImagePicker = ImagePicker();

    bool _isCapturingImage = false;

    // =========================================================================
    // NEW: CROSS-PLATFORM IMAGE VALIDATION
    // =========================================================================

    bool get _hasPreviewImage {
      if (kIsWeb) {
        return _webPreviewImage?.isNotEmpty == true;
      }

      return _previewImage != null;
    }

    bool get _hasUploadedImage {
      if (kIsWeb) {
        return _webUploadedImage?.isNotEmpty == true;
      }

      return _uploadedImage != null;
    }

  final TextEditingController openingKmController = TextEditingController();

  final TextEditingController closingKmController = TextEditingController();

  final TextEditingController routeController = TextEditingController();

  final TextEditingController remarkController = TextEditingController();

  String? selectedVehicleId;

  String latitude = '';
  String longitude = '';
  String address = '';

  Position? _punchInPosition;

  String _punchInAddress = '';

  int? _punchInUserId;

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

    openingKmController.addListener(_onRequiredFieldChanged);
    routeController.addListener(_onRequiredFieldChanged);

    _loadVehicleTypes();
  }

  // ===========================================================================
  // LOAD VEHICLE TYPES
  // ===========================================================================

  void _onRequiredFieldChanged() {
    setState(() {});
  }




  // bool _canSubmit(VehicleTypeEntity? vehicle) {
  //   return !isLoading &&
  //       selectedVehicleId != null &&
  //       selectedVehicleId!.trim().isNotEmpty &&
  //       vehicle != null &&
  //       routeController.text.trim().isNotEmpty &&
  //       _uploadedImage != null &&
  //       (vehicle.openingClosingKm == '0' ||
  //           _validateKm(openingKmController.text, 'Opening KM') == null);
  // }


// UPDATED: WEB AND MOBILE SUBMISSION VALIDATION


bool _canSubmit(VehicleTypeEntity? vehicle) {
  return !isLoading &&
      !_submittedSuccessfully && // NEW
      !_isCapturingImage &&
      !_voiceActive &&
      selectedVehicleId != null &&
      selectedVehicleId!.trim().isNotEmpty &&
      vehicle != null &&
      routeController.text.trim().isNotEmpty &&
      _hasUploadedImage &&
      (
        vehicle.openingClosingKm == '0' ||
        _validateKm(
          openingKmController.text,
          'Opening KM',
        ) == null
      );
}



  Future<void> _loadVehicleTypes() async {
    final userData = await SecureStorage.instance.getUserData();

    final userId = int.tryParse(userData?['user_id']?.toString() ?? '');

    if (!mounted || userId == null) {
      return;
    }

    context.read<QuickAcessBloc>().add(
      VehicleTypeEvent(userId, DateFormat('yyyy-MM-dd').format(DateTime.now())),
    );
  }

  // ===========================================================================
  // CAMERA
  // ===========================================================================

  

// Future<void> _captureImage() async {
//   try {
//     // ============================================================
//     // 1. CAPTURE ORIGINAL IMAGE
//     // ============================================================

//     final File? originalImage =
//         await AppImagePicker.instance.pickFromCamera();

//     if (originalImage == null) {
//       return;
//     }

//       if (originalImage == null) {
//         return;
//       }

//       // ============================================================
//       // 2. CAPTURE CURRENT DATE AND TIME
//       // ============================================================

//       final DateTime capturedAt = DateTime.now();

//       final String photoDateTime = DateFormat(
//         'dd/MM/yyyy hh:mm:ss a',
//       ).format(capturedAt);

//       debugPrint('PHOTO DATE TIME: $photoDateTime');

//       if (!await originalImage.exists()) {
//         debugPrint('ORIGINAL IMAGE NOT FOUND');
//         return;
//       }

//       final int originalSize = await originalImage.length();

//       debugPrint('ORIGINAL IMAGE PATH: ${originalImage.path}');

//       debugPrint(
//         'ORIGINAL IMAGE SIZE: '
//         '${(originalSize / 1024).toStringAsFixed(2)} KB',
//       );

//       // ============================================================
//       // 3. HIGH QUALITY IMAGE COMPRESSION
//       // ============================================================

//       final File? compressedImage = await ImageCompression.compressImage(
//         originalImage,
//         maxWidth: 1200,
//         maxHeight: 1200,
//         quality: 85,
//       );

//       File finalImage = originalImage;

//       if (compressedImage != null && await compressedImage.exists()) {
//         finalImage = compressedImage;
//       }

//       // ============================================================
//       // 4. REMOVE BLACK LEFT AND RIGHT BARS
//       // ============================================================

//       final File croppedImage = await ImageSideCrop.crop(
//         source: finalImage,
//         sidePercent: 0.12,
//       );

//       finalImage = croppedImage;

//       debugPrint('FINAL CROPPED IMAGE: ${finalImage.path}');

//       // ============================================================
//       // 5. KEEP IMAGE WITHOUT GPS FOR MOBILE PREVIEW
//       // ============================================================

//       final File previewImage = finalImage;

//       // ============================================================
//       // 6. GET CURRENT GPS LOCATION
//       // ============================================================

//       final Position? position = await LocationUtil.instance
//           .getCurrentLocation();

//       if (position == null) {
//         throw Exception(
//           'Current GPS location unavailable. Enable GPS and retry.',
//         );
//       }

//       final String photoLatitude = position.latitude.toStringAsFixed(6);

//       final String photoLongitude = position.longitude.toStringAsFixed(6);

//       debugPrint('========== PUNCH IN PHOTO GPS ==========');
//       debugPrint('LATITUDE: $photoLatitude');
//       debugPrint('LONGITUDE: $photoLongitude');
//       debugPrint('ACCURACY: ${position.accuracy}');

//       // ============================================================
//       // 7. GET CURRENT GEO ADDRESS
//       // ============================================================

//       String photoAddress = '';

//       try {
//         photoAddress = await LocationUtil.instance.getAddress(
//           position.latitude,
//           position.longitude,
//         );
//       } catch (e) {
//         debugPrint('GEO ADDRESS ERROR: $e');
//       }

//       if (photoAddress.trim().isEmpty) {
//         photoAddress = 'Not available';
//       }

//       debugPrint('GEO ADDRESS: $photoAddress');

//       // ============================================================
//       // 8. CREATE GPS STAMPED IMAGE FOR API ONLY
//       // ============================================================

//       final File gpsStampedImage = await GeoImageStampNew.addLocation(
//         imageFile: previewImage,
//         latitude: photoLatitude,
//         longitude: photoLongitude,
//         address: photoAddress,
//         dateTime: photoDateTime,
//       );

//       if (!await gpsStampedImage.exists()) {
//         throw Exception('GPS stamped image not created');
//       }

//       // ============================================================
//       // 9. DEBUG BOTH IMAGES
//       // ============================================================

//       final int previewSize = await previewImage.length();

//       final int uploadSize = await gpsStampedImage.length();

//       debugPrint('========== FINAL PUNCH IN PHOTO ==========');

//       debugPrint('PREVIEW IMAGE: ${previewImage.path}');

//       debugPrint(
//         'PREVIEW SIZE: '
//         '${(previewSize / 1024).toStringAsFixed(2)} KB',
//       );

//       debugPrint('UPLOAD IMAGE: ${gpsStampedImage.path}');

//       debugPrint(
//         'UPLOAD SIZE: '
//         '${(uploadSize / 1024).toStringAsFixed(2)} KB',
//       );

//       debugPrint('DATE TIME: $photoDateTime');
//       debugPrint('LATITUDE: $photoLatitude');
//       debugPrint('LONGITUDE: $photoLongitude');
//       debugPrint('ADDRESS: $photoAddress');

//       debugPrint('===========================================');

//       // ============================================================
//       // 10. SAVE BOTH IMAGES
//       // ============================================================

//       if (!mounted) {
//         return;
//       }

//       setState(() {
//         // Mobile preview without GPS details
//         _previewImage = previewImage;

//         // API upload with GPS details and date time
//         _uploadedImage = gpsStampedImage;
//       });
//     } catch (e, stackTrace) {
//       debugPrint('CAPTURE IMAGE ERROR: $e');
//       debugPrint('$stackTrace');

//       if (!mounted) {
//         return;
//       }

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             'Failed to capture image: $e',
//             style: AppTextStyles.body,
//           ),
//         ),
//       );
//     }
//   }


  
Future<void> _captureImage() async {
  if (_isCapturingImage || isLoading || _voiceActive || !mounted) {
    return;
  }

  // ============================================================
  // NEW: WEB IMAGE CAPTURE
  // ============================================================

  if (kIsWeb) {
    await _captureWebImage();
    return;
  }

  // ============================================================
  // EXISTING: ANDROID / IOS IMAGE CAPTURE
  // ============================================================

  setState(() {
    _isCapturingImage = true;
  });

  try {
    // STEP 1: CAPTURE ORIGINAL IMAGE

    final File? originalImage =
        await AppImagePicker.instance.pickFromCamera();

    if (originalImage == null || !mounted) {
      return;
    }

    // STEP 2: CAPTURE DATE AND TIME

    final DateTime capturedAt = DateTime.now();

    final String photoDateTime = DateFormat(
      'dd/MM/yyyy hh:mm:ss a',
    ).format(capturedAt);

    debugPrint('PHOTO DATE TIME: $photoDateTime');

    if (!await originalImage.exists()) {
      throw Exception('Original image not found');
    }

    final int originalSize = await originalImage.length();

    debugPrint('ORIGINAL IMAGE PATH: ${originalImage.path}');

    debugPrint(
      'ORIGINAL IMAGE SIZE: '
      '${(originalSize / 1024).toStringAsFixed(2)} KB',
    );

    // STEP 3: IMAGE COMPRESSION

    final File? compressedImage =
        await ImageCompression.compressImage(
      originalImage,
      maxWidth: 1200,
      maxHeight: 1200,
      quality: 85,
    );

    File finalImage = originalImage;

    if (compressedImage != null &&
        await compressedImage.exists()) {
      finalImage = compressedImage;
    }

    // STEP 4: REMOVE SIDE BLACK BARS

    final File croppedImage = await ImageSideCrop.crop(
      source: finalImage,
      sidePercent: 0.12,
    );

    finalImage = croppedImage;

    // STEP 5: NORMAL PREVIEW IMAGE

    final File previewImage = finalImage;

    // STEP 6: GET GPS LOCATION

    final Position? position =
        await LocationUtil.instance.getCurrentLocation();

    if (position == null) {
      throw Exception(
        'Current GPS location unavailable. Enable GPS and retry.',
      );
    }

    final String photoLatitude =
        position.latitude.toStringAsFixed(6);

    final String photoLongitude =
        position.longitude.toStringAsFixed(6);

    debugPrint('LATITUDE: $photoLatitude');
    debugPrint('LONGITUDE: $photoLongitude');

    // STEP 7: GET GEO ADDRESS

    String photoAddress = '';

    try {
      photoAddress = await LocationUtil.instance.getAddress(
        position.latitude,
        position.longitude,
      );
    } catch (e) {
      debugPrint('GEO ADDRESS ERROR: $e');
    }

    if (photoAddress.trim().isEmpty) {
      photoAddress = 'Not available';
    }

    // STEP 8: GPS STAMPED IMAGE

    final File gpsStampedImage =
        await GeoImageStampNew.addLocation(
      imageFile: previewImage,
      latitude: photoLatitude,
      longitude: photoLongitude,
      address: photoAddress,
      dateTime: photoDateTime,
    );

    if (!await gpsStampedImage.exists()) {
      throw Exception('GPS stamped image not created');
    }

    final int previewSize = await previewImage.length();

    final int uploadSize = await gpsStampedImage.length();

    debugPrint(
      'PREVIEW SIZE: '
      '${(previewSize / 1024).toStringAsFixed(2)} KB',
    );

    debugPrint(
      'UPLOAD SIZE: '
      '${(uploadSize / 1024).toStringAsFixed(2)} KB',
    );

    // STEP 9: SAVE MOBILE IMAGES

    if (!mounted) return;

    setState(() {
      _previewImage = previewImage;
      _uploadedImage = gpsStampedImage;
    });

    debugPrint('MOBILE IMAGE SET SUCCESSFULLY');

  } catch (e, stackTrace) {

    debugPrint('CAPTURE IMAGE ERROR: $e');
    debugPrint('STACK TRACE: $stackTrace');

    if (!mounted) return;

    _showMessage('Failed to capture image: $e');

  } finally {

    if (mounted) {
      setState(() {
        _isCapturingImage = false;
      });
    }
  }
}




// ===========================================================================
// NEW: COMPLETE WEB IMAGE CAPTURE
// ===========================================================================

Future<void> _captureWebImage() async {
  if (_isCapturingImage || isLoading || _voiceActive || !mounted) {
    return;
  }

  setState(() {
    _isCapturingImage = true;
  });

  String currentStep = 'CAMERA';

  try {
    debugPrint('======================================');
    debugPrint('WEB IMAGE CAPTURE STARTED');
    debugPrint('======================================');

    // ============================================================
    // STEP 1: CAPTURE / SELECT IMAGE
    // ============================================================

    currentStep = 'CAMERA';

    final XFile? capturedImage =
        await _webImagePicker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 85,
    );

    if (capturedImage == null || !mounted) {
      debugPrint('WEB IMAGE CAPTURE CANCELLED');
      return;
    }

    final DateTime capturedAt = DateTime.now();

    final String photoDateTime = DateFormat(
      'dd/MM/yyyy hh:mm:ss a',
    ).format(capturedAt);

    // Clear previous upload image after a new capture.
    setState(() {
      _webPreviewImage = null;
      _webUploadedImage = null;
    });

    // ============================================================
    // STEP 2: READ IMAGE BYTES
    // ============================================================

    currentStep = 'READ IMAGE BYTES';

    final Uint8List originalBytes =
        await capturedImage.readAsBytes();

    if (originalBytes.isEmpty) {
      throw Exception('Captured image is empty');
    }

    debugPrint('WEB IMAGE NAME: ${capturedImage.name}');

    debugPrint(
      'ORIGINAL IMAGE SIZE: '
      '${(originalBytes.length / 1024).toStringAsFixed(2)} KB',
    );

    // ============================================================
    // STEP 3: RESIZE AND COMPRESS IMAGE
    // ============================================================

    currentStep = 'IMAGE COMPRESSION';

    final Uint8List previewBytes =
        WebImageProcessor.prepareImage(
      originalBytes,
      maxWidth: 1200,
      maxHeight: 1200,
      quality: 85,

      // Do not crop valid webcam image content.
      // Use 0.12 only if your Web image contains side black bars.
      sidePercent: 0.0,
    );

    if (!mounted) return;

    // ============================================================
    // STEP 4: DISPLAY PREVIEW IMMEDIATELY
    // ============================================================

    currentStep = 'SET IMAGE PREVIEW';

    setState(() {
      _webPreviewImage = previewBytes;
    });

    debugPrint('WEB IMAGE PREVIEW SET SUCCESSFULLY');

    // ============================================================
    // STEP 5: GET GPS LOCATION
    // ============================================================

    currentStep = 'CURRENT LOCATION';

    final Position? position =
        await LocationUtil.instance.getCurrentLocation();

    if (position == null) {
      throw Exception(
        'Current location unavailable. '
        'Please allow browser location permission.',
      );
    }

    if (!mounted) return;

    final String photoLatitude =
        position.latitude.toStringAsFixed(6);

    final String photoLongitude =
        position.longitude.toStringAsFixed(6);

    debugPrint('WEB PHOTO LOCATION RECEIVED');
    debugPrint('LATITUDE: $photoLatitude');
    debugPrint('LONGITUDE: $photoLongitude');
    debugPrint('ACCURACY: ${position.accuracy}');

    // ============================================================
    // STEP 6: GET GEO ADDRESS
    // ============================================================

    currentStep = 'GEO ADDRESS';

    String photoAddress = '';

    try {
      photoAddress = await LocationUtil.instance.getAddress(
        position.latitude,
        position.longitude,
      );
    } catch (e) {
      debugPrint('WEB GEO ADDRESS ERROR: $e');
    }

    if (photoAddress.trim().isEmpty) {
      photoAddress = 'Not available';
    }

    if (!mounted) return;

    // ============================================================
    // STEP 7: CREATE GPS STAMPED IMAGE
    // ============================================================

    currentStep = 'GPS IMAGE STAMPING';

    final Uint8List stampedBytes =
        WebImageProcessor.addLocation(
      imageBytes: previewBytes,
      latitude: photoLatitude,
      longitude: photoLongitude,
      address: photoAddress,
      dateTime: photoDateTime,
      quality: 85,
    );

    if (stampedBytes.isEmpty) {
      throw Exception('GPS stamped image not generated');
    }

    // ============================================================
    // STEP 8: SAVE FINAL UPLOAD IMAGE
    // ============================================================

    if (!mounted) return;

    setState(() {
      _webPreviewImage = previewBytes;
      _webUploadedImage = stampedBytes;
    });

    debugPrint('======================================');
    debugPrint('WEB IMAGE CAPTURE SUCCESSFUL');

    debugPrint(
      'PREVIEW SIZE: '
      '${(previewBytes.length / 1024).toStringAsFixed(2)} KB',
    );

    debugPrint(
      'UPLOAD SIZE: '
      '${(stampedBytes.length / 1024).toStringAsFixed(2)} KB',
    );

    debugPrint('PHOTO DATE TIME: $photoDateTime');
    debugPrint('GPS IMAGE STAMP COMPLETED');
    debugPrint('======================================');

  } catch (e, stackTrace) {

    debugPrint('======================================');
    debugPrint('WEB IMAGE CAPTURE ERROR');
    debugPrint('FAILED STEP: $currentStep');
    debugPrint('ERROR: $e');
    debugPrint('STACK TRACE: $stackTrace');
    debugPrint('======================================');

    if (!mounted) return;

    _showMessage(
      'Failed at $currentStep: $e',
    );

  } finally {

    if (mounted) {
      setState(() {
        _isCapturingImage = false;
      });
    }
  }
}



  // // ===========================================================================
  // // SUBMIT PUNCH
  // // ===========================================================================

  // Future<void> _submitPunch() async {
  //   if (isLoading) {
  //     debugPrint('PUNCH IN: Already loading, submit ignored');

  //     return;
  //   }

  //   if (!_formKey.currentState!.validate()) {
  //     debugPrint('PUNCH IN: Form validation failed');

  //     return;
  //   }

  //   final userData = await SecureStorage.instance.getUserData();

  //   debugPrint('========== PUNCH IN SUBMIT ==========');

  //   debugPrint('User data: $userData');

  //   final userId = int.tryParse(userData?['user_id']?.toString() ?? '');

  //   if (userId == null) {
  //     debugPrint('PUNCH IN ERROR: User ID not found');

  //     if (!mounted) {
  //       return;
  //     }

  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text(
  //           'User information not found',
  //           style: AppTextStyles.body,
  //         ),
  //       ),
  //     );

  //     return;
  //   }

  //   debugPrint('User ID: $userId');

  //   _punchInUserId = userId;

  //   final vehicleTypeId = selectedVehicleId;

  //   if (vehicleTypeId == null || vehicleTypeId.isEmpty) {
  //     debugPrint('PUNCH IN ERROR: Vehicle type not selected');

  //     if (!mounted) {
  //       return;
  //     }

  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text(
  //           'Please select a vehicle type',
  //           style: AppTextStyles.body,
  //         ),
  //       ),
  //     );

  //     return;
  //   }

  //   debugPrint('Vehicle Type ID: $vehicleTypeId');

  //   setState(() {
  //     isLoading = true;
  //     _submissionSent = false;
  //   });

  //   try {
  //     // -----------------------------------------------------------------------
  //     // BATTERY
  //     // -----------------------------------------------------------------------

  //     final batteryInfo = await DeviceInfoUtil.instance.getBatteryInfo();

  //     debugPrint('Battery Info: $batteryInfo');

  //     // -----------------------------------------------------------------------
  //     // NETWORK
  //     // -----------------------------------------------------------------------

  //     final networkInfo = await DeviceInfoUtil.instance.getNetworkInfo();

  //     debugPrint('Network Info: $networkInfo');

  //     // -----------------------------------------------------------------------
  //     // LOCATION
  //     // -----------------------------------------------------------------------

  //     final position = await LocationUtil.instance.getCurrentLocation();

  //     if (position != null) {
  //       _punchInPosition = position;

  //       latitude = position.latitude.toString();

  //       longitude = position.longitude.toString();

  //       debugPrint('Latitude: $latitude');

  //       debugPrint('Longitude: $longitude');

  //       debugPrint('Accuracy: ${position.accuracy}');

  //       address = await LocationUtil.instance.getAddress(
  //         position.latitude,
  //         position.longitude,
  //       );

  //       _punchInAddress = address;

  //       debugPrint('Geo Address: $address');
  //     } else {
  //       _punchInPosition = null;

  //       _punchInAddress = '';

  //       debugPrint('Location: NOT AVAILABLE');
  //     }

  //     // -----------------------------------------------------------------------
  //     // IMAGE -> BASE64
  //     // -----------------------------------------------------------------------

  //     String? startingImageBase64;

  //     if (_uploadedImage != null) {
  //       debugPrint('Starting image path: ${_uploadedImage!.path}');

  //       if (await _uploadedImage!.exists()) {
  //         final imageBytes = await _uploadedImage!.readAsBytes();

  //         startingImageBase64 = base64Encode(imageBytes);

  //         debugPrint(
  //           'Starting image Base64 length: '
  //           '${startingImageBase64.length}',
  //         );
  //       } else {
  //         debugPrint('Starting image file does not exist');
  //       }
  //     } else {
  //       debugPrint('Starting image: NOT SELECTED');
  //     }

  //     // -----------------------------------------------------------------------
  //     // FORM DATA
  //     // -----------------------------------------------------------------------

  //     final pinRemark = remarkController.text.trim();

  //     final startingClosingKmAmount = openingKmController.text.trim();

  //     final route = routeController.text.trim();

  //     debugPrint('Pin Remark: $pinRemark');

  //     debugPrint(
  //       'Starting KM Amount: '
  //       '$startingClosingKmAmount',
  //     );

  //     debugPrint('Route: $route');

  //     // -----------------------------------------------------------------------
  //     // DEBUG
  //     // -----------------------------------------------------------------------

  //     debugPrint(
  //       'Previous Punch Status: '
  //       '${widget.punchStat?.inOutStatus}',
  //     );

  //     debugPrint('Current Action: PUNCH IN');

  //     debugPrint('In/Out Status: 1');

  //     debugPrint('Activity ID: 3');

  //     debugPrint('========== FINAL PUNCH IN DATA ==========');

  //     debugPrint('user_id: $userId');

  //     debugPrint('in_out_status: 1');

  //     debugPrint('differenceByAndroid: 0.0');

  //     debugPrint('locationHistoryString:');

  //     debugPrint('strBatteryInfo: $batteryInfo');

  //     debugPrint('strNetworkInfo: $networkInfo');

  //     debugPrint('pinRemark: $pinRemark');

  //     debugPrint(
  //       'strStartingClosingKmAmount: '
  //       '$startingClosingKmAmount',
  //     );

  //     debugPrint('strVehicleTypeId: $vehicleTypeId');

  //     debugPrint('route: $route');

  //     debugPrint('latitude: $latitude');

  //     debugPrint('longitude: $longitude');

  //     debugPrint('networkLatitude: $latitude');

  //     debugPrint('networkLongitude: $longitude');

  //     debugPrint('gpsLatitude: $latitude');

  //     debugPrint('gpsLongitude: $longitude');

  //     debugPrint('geoAddress: $address');

  //     debugPrint('activityId: 3');

  //     if (startingImageBase64 != null && startingImageBase64.isNotEmpty) {
  //       debugPrint(
  //         'startingKmImage: '
  //         '${startingImageBase64.length} '
  //         'Base64 characters',
  //       );
  //     } else {
  //       debugPrint('startingKmImage: NOT SENT');
  //     }

  //     debugPrint('date: NOT SENT');

  //     debugPrint('time: NOT SENT');

  //     debugPrint('closingKmImage: NOT SENT');

  //     debugPrint('isForceOutPunch: NOT SENT');

  //     debugPrint('==========================================');

  //     if (!mounted) {
  //       return;
  //     }

  //     // -----------------------------------------------------------------------
  //     // DISPATCH
  //     // -----------------------------------------------------------------------

  //     context.read<QuickAcessBloc>().add(
  //       PunchInOutDetailsAddEvent(
  //         userId: userId,

  //         inOutStatus: '1',

  //         differenceByAndroid: '0.0',

  //         locationHistoryString: '',

  //         batteryInfo: batteryInfo,

  //         networkInfo: networkInfo,

  //         pinRemark: pinRemark,

  //         startingClosingKmAmount: startingClosingKmAmount,

  //         vehicleTypeId: vehicleTypeId,

  //         route: route,

  //         latitude: latitude,

  //         longitude: longitude,

  //         networkLatitude: latitude,

  //         networkLongitude: longitude,

  //         gpsLatitude: latitude,

  //         gpsLongitude: longitude,

  //         geoAddress: address,

  //         startingKmImage: startingImageBase64,

  //         activityId: '3',
  //       ),
  //     );

  //     _submissionSent = true;

  //     debugPrint('PUNCH IN EVENT DISPATCHED SUCCESSFULLY');

  //     debugPrint('========================================');
  //   } catch (e, stackTrace) {
  //     debugPrint('========== PUNCH IN ERROR ==========');

  //     debugPrint('Error: $e');

  //     debugPrint('StackTrace: $stackTrace');

  //     debugPrint('====================================');

  //     if (!mounted) {
  //       return;
  //     }

  //     setState(() {
  //       isLoading = false;
  //       _submissionSent = false;
  //     });

  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(content: Text(e.toString(), style: AppTextStyles.body)),
  //     );
  //   }
  // }



  
// ===========================================================================
// SUBMIT PUNCH - WEB AND MOBILE COMPATIBLE
// ===========================================================================

Future<void> _submitPunch() async {

  // =========================================================================
  // UPDATED: PREVENT DUPLICATE SUBMISSION
  // =========================================================================

 // UPDATED: Prevent duplicate submission after success.

if (isLoading ||
    _submittedSuccessfully || // NEW
    _isCapturingImage ||
    _voiceActive ||
    !mounted) {

  debugPrint(
    'PUNCH IN: Submission ignored',
  );

  return;
}

  // =========================================================================
  // UPDATED: SAFE FORM VALIDATION
  // =========================================================================

  if (_formKey.currentState?.validate() != true) {

    debugPrint(
      'PUNCH IN: Form validation failed',
    );

    return;
  }

  // =========================================================================
  // NEW: CROSS-PLATFORM IMAGE VALIDATION
  // =========================================================================

  if (!_hasUploadedImage) {

    _showMessage(
      'Please capture a valid verification photo',
    );

    return;
  }

  // =========================================================================
  // VEHICLE VALIDATION
  // =========================================================================

  final vehicleTypeId = selectedVehicleId;

  if (vehicleTypeId == null ||
      vehicleTypeId.trim().isEmpty) {

    debugPrint(
      'PUNCH IN ERROR: Vehicle type not selected',
    );

    _showMessage(
      'Please select a vehicle type',
    );

    return;
  }

  debugPrint('Vehicle Type ID: $vehicleTypeId');

  // =========================================================================
  // START LOADING
  // =========================================================================

  setState(() {
    isLoading = true;
    _submissionSent = false;
  });

  // NEW: Identify exact failed operation.

  String currentStep = 'USER INFORMATION';

  debugPrint('======================================');
  debugPrint('PUNCH IN STARTED');
  debugPrint('IS WEB: $kIsWeb');
  debugPrint('PLATFORM: $defaultTargetPlatform');
  debugPrint('======================================');

  try {

    // =======================================================================
    // STEP 1: USER INFORMATION
    // =======================================================================

    currentStep = 'USER INFORMATION';

    final userData =
        await SecureStorage.instance.getUserData();

    if (!mounted) return;

    final userId = int.tryParse(
      userData?['user_id']?.toString() ?? '',
    );

    if (userId == null || userId <= 0) {

      throw Exception(
        'User information not found',
      );
    }

    debugPrint('User ID: $userId');

    _punchInUserId = userId;

    // =======================================================================
    // UPDATED: BATTERY AND NETWORK INFORMATION
    // =======================================================================

    String batteryInfo = '';
    String networkInfo = '';

    if (kIsWeb) {

      // ---------------------------------------------------------------------
      // STEP 2: WEB BATTERY INFORMATION
      // ---------------------------------------------------------------------

      currentStep = 'WEB BATTERY INFORMATION';

      debugPrint('GETTING WEB BATTERY INFORMATION');

      try {

        batteryInfo = await DeviceInfoUtil.instance
            .getBatteryInfo()
            .timeout(
              const Duration(seconds: 10),
            );

      } catch (e, stackTrace) {

        debugPrint('WEB BATTERY ERROR: $e');
        debugPrint('STACK TRACE: $stackTrace');

        batteryInfo = '';
      }

      if (!mounted) return;

      // ---------------------------------------------------------------------
      // STEP 3: WEB NETWORK INFORMATION
      // ---------------------------------------------------------------------

      currentStep = 'WEB NETWORK INFORMATION';

      debugPrint('GETTING WEB NETWORK INFORMATION');

      try {

        networkInfo = await DeviceInfoUtil.instance
            .getNetworkInfo()
            .timeout(
              const Duration(seconds: 10),
            );

      } catch (e, stackTrace) {

        debugPrint('WEB NETWORK ERROR: $e');
        debugPrint('STACK TRACE: $stackTrace');
  Future<void> _captureImage() async {
    try {
      // ============================================================
      // 1. CAPTURE ORIGINAL IMAGE
      // ============================================================

      final File? originalImage = await AppImagePicker.instance
          .pickFromCamera();

      if (originalImage == null) {
        return;
      }

        networkInfo = '';
      }

    } else {

      // ---------------------------------------------------------------------
      // EXISTING ANDROID / IOS BATTERY INFORMATION
      // ---------------------------------------------------------------------

      currentStep = 'MOBILE BATTERY INFORMATION';

      batteryInfo =
          await DeviceInfoUtil.instance.getBatteryInfo();

      if (!mounted) return;

      // ---------------------------------------------------------------------
      // EXISTING ANDROID / IOS NETWORK INFORMATION
      // ---------------------------------------------------------------------

      currentStep = 'MOBILE NETWORK INFORMATION';

      networkInfo =
          await DeviceInfoUtil.instance.getNetworkInfo();
    }

    if (!mounted) return;

    debugPrint('Battery Info: $batteryInfo');
    debugPrint('Network Info: $networkInfo');

    // =======================================================================
    // STEP 4: CURRENT LOCATION
    // =======================================================================

    currentStep = 'CURRENT LOCATION';

    debugPrint('GETTING CURRENT LOCATION');

    // UPDATED: Clear previous location values.

    latitude = '';
    longitude = '';
    address = '';

    _punchInPosition = null;
    _punchInAddress = '';

    final Position? position = kIsWeb
        ? await LocationUtil.instance
            .getCurrentLocation()
            .timeout(
              const Duration(seconds: 45),
            )
        : await LocationUtil.instance.getCurrentLocation();

    if (!mounted) return;

    if (position != null) {

      _punchInPosition = position;

      latitude = position.latitude.toString();

      longitude = position.longitude.toString();

      debugPrint('LOCATION RECEIVED SUCCESSFULLY');

      debugPrint('Latitude: $latitude');

      debugPrint('Longitude: $longitude');

      debugPrint('Accuracy: ${position.accuracy}');

      // =====================================================================
      // STEP 5: GET GEO ADDRESS
      // =====================================================================

      currentStep = 'GEO ADDRESS';

      if (kIsWeb) {

        // UPDATED: WEB ADDRESS HANDLING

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

          debugPrint('STACK TRACE: $stackTrace');

          address = '';
        }

      } else {

        // EXISTING MOBILE ADDRESS HANDLING

        address = await LocationUtil.instance.getAddress(
          position.latitude,
          position.longitude,
        );
      }

      _punchInAddress = address;

      debugPrint('Geo Address: $address');

    } else {

      _punchInPosition = null;

      _punchInAddress = '';

      debugPrint('Location: NOT AVAILABLE');

      // NEW: Prevent Web punch without location.

      if (kIsWeb) {

        throw Exception(
          'Current location unavailable. '
          'Please allow browser location permission.',
        );
      }

      // Existing mobile behavior retained.
    }

    if (!mounted) return;

    // =======================================================================
    // STEP 6: IMAGE TO BASE64
    // UPDATED: WEB AND MOBILE COMPATIBLE
    // =======================================================================

    currentStep = 'IMAGE TO BASE64';

    String? startingImageBase64;

    if (kIsWeb) {

      // =====================================================================
      // NEW: WEB IMAGE PROCESSING
      // =====================================================================

      debugPrint('PROCESSING WEB IMAGE BYTES');

      final Uint8List? imageBytes = _webUploadedImage;

      if (imageBytes == null || imageBytes.isEmpty) {

        throw Exception(
          'Web verification image is not ready. '
          'Please capture the image again.',
        );
      }

      // WEB: Convert GPS stamped bytes directly to Base64.

      startingImageBase64 = base64Encode(imageBytes);

      debugPrint(
        'WEB IMAGE SIZE: '
        '${(imageBytes.length / 1024).toStringAsFixed(2)} KB',
      );

      debugPrint(
        'WEB IMAGE BASE64 LENGTH: '
        '${startingImageBase64.length}',
      );

    } else {

      // =====================================================================
      // EXISTING: ANDROID / IOS IMAGE PROCESSING
      // =====================================================================

      debugPrint('PROCESSING MOBILE IMAGE FILE');

      final File? imageFile = _uploadedImage;

      if (imageFile == null) {

        throw Exception(
          'Verification image not selected',
        );
      }

      debugPrint(
        'Starting image path: ${imageFile.path}',
      );

      if (!await imageFile.exists()) {

        throw Exception(
          'Starting image file does not exist',
        );
      }

      final imageBytes =
          await imageFile.readAsBytes();

      if (imageBytes.isEmpty) {

        throw Exception(
          'Captured image is empty',
        );
      }

      startingImageBase64 = base64Encode(imageBytes);

      debugPrint(
        'MOBILE IMAGE BASE64 LENGTH: '
        '${startingImageBase64.length}',
      );
    }

    // =======================================================================
    // NEW: FINAL IMAGE VALIDATION
    // =======================================================================

    if (startingImageBase64 == null ||
        startingImageBase64.isEmpty) {

      throw Exception(
        'Unable to prepare verification image',
      );
    }

    if (!mounted) return;

    // =======================================================================
    // STEP 7: FORM DATA
    // =======================================================================

    currentStep = 'FORM DATA';

    final pinRemark =
        remarkController.text.trim();

    final startingClosingKmAmount =
        openingKmController.text.trim();

    final route =
        routeController.text.trim();

    debugPrint('Pin Remark: $pinRemark');

    debugPrint(
      'Starting KM Amount: '
      '$startingClosingKmAmount',
    );

    debugPrint('Route: $route');

    // =======================================================================
    // STEP 8: DEBUG FINAL API PARAMETERS
    // =======================================================================

    debugPrint(
      'Previous Punch Status: '
      '${widget.punchStat?.inOutStatus}',
    );

    debugPrint('Current Action: PUNCH IN');

    debugPrint('In/Out Status: 1');

    debugPrint('Activity ID: 3');

    debugPrint('========== FINAL PUNCH IN DATA ==========');

    debugPrint('IS WEB: $kIsWeb');

    debugPrint('user_id: $userId');

    debugPrint('in_out_status: 1');

    debugPrint('differenceByAndroid: 0.0');

    debugPrint('locationHistoryString:');

    debugPrint('strBatteryInfo: $batteryInfo');

    debugPrint('strNetworkInfo: $networkInfo');

    debugPrint('pinRemark: $pinRemark');

    debugPrint(
      'strStartingClosingKmAmount: '
      '$startingClosingKmAmount',
    );

    debugPrint('strVehicleTypeId: $vehicleTypeId');

    debugPrint('route: $route');

    debugPrint('latitude: $latitude');

    debugPrint('longitude: $longitude');

    debugPrint('networkLatitude: $latitude');

    debugPrint('networkLongitude: $longitude');

    debugPrint('gpsLatitude: $latitude');

    debugPrint('gpsLongitude: $longitude');

    debugPrint('geoAddress: $address');

    debugPrint('activityId: 3');

    debugPrint(
      'startingKmImage: '
      '${startingImageBase64.length} Base64 characters',
    );

    debugPrint('date: NOT SENT');

    debugPrint('time: NOT SENT');

    debugPrint('closingKmImage: NOT SENT');

    debugPrint('isForceOutPunch: NOT SENT');

    debugPrint('==========================================');

    if (!mounted) return;

    // =======================================================================
    // STEP 9: DISPATCH API EVENT
    // =======================================================================

    currentStep = 'API EVENT SUBMISSION';

    // UPDATED:
    // Set submission status before dispatching the event.

    _submissionSent = true;

    context.read<QuickAcessBloc>().add(
      PunchInOutDetailsAddEvent(

        userId: userId,

        inOutStatus: '1',

        differenceByAndroid: '0.0',

        locationHistoryString: '',

        batteryInfo: batteryInfo,

        networkInfo: networkInfo,

        pinRemark: pinRemark,

        startingClosingKmAmount: startingClosingKmAmount,

        vehicleTypeId: vehicleTypeId,

        route: route,

        latitude: latitude,

        longitude: longitude,

        networkLatitude: latitude,

        networkLongitude: longitude,

        gpsLatitude: latitude,

        gpsLongitude: longitude,

        geoAddress: address,

        // SAME API PARAMETER FOR WEB AND MOBILE

        startingKmImage: startingImageBase64,

        activityId: '3',
      ),
    );

    debugPrint(
      'PUNCH IN EVENT DISPATCHED SUCCESSFULLY',
    );

    debugPrint('========================================');

    // Existing BlocConsumer listener handles API response.

  } catch (e, stackTrace) {

    // =======================================================================
    // UPDATED: COMPLETE ERROR HANDLING
    // =======================================================================

    debugPrint('========== PUNCH IN ERROR ==========');

    debugPrint('FAILED STEP: $currentStep');

    debugPrint('IS WEB: $kIsWeb');

    debugPrint('Error: $e');

    debugPrint('StackTrace: $stackTrace');

    debugPrint('====================================');

    if (!mounted) return;

    setState(() {
      isLoading = false;
      _submissionSent = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),

        content: Text(
          'Failed at $currentStep: $e',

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
  //   openingKmController.dispose();
  //   closingKmController.dispose();
  //   routeController.dispose();
  //   remarkController.dispose();

  //   super.dispose();
  // }

  @override
  void dispose() {
    openingKmController.dispose();
    closingKmController.dispose();
    routeController.dispose();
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
        title: 'Punch In',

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



          // listener: (context, state) async {
          //   if (!isLoading || !_submissionSent) {
          //     return;
          //   }

          //   if (state.quickAccessStatus ==
          //       QuickAccessStatus.punchStatusSuccess) {
          //     debugPrint('========================================');

          //     debugPrint('PUNCH API SUCCESS');

          //     debugPrint('NOW SAVING LOCATION TO LOCAL DB');

          //     debugPrint('========================================');

          //     if (_punchInUserId != null && _punchInPosition != null) {
          //       context.read<QuickAcessBloc>().add(
          //         SavePunchInLocationEvent(
          //           userId: _punchInUserId!,

          //           latitude: _punchInPosition!.latitude.toString(),

          //           longitude: _punchInPosition!.longitude.toString(),

          //           geoAddress: _punchInAddress,

          //           capturedAt: DateTime.now().millisecondsSinceEpoch,

          //           accuracy: _punchInPosition!.accuracy,

          //           provider: 'gps',
          //         ),
          //       );

          //       await BackgroundLocationService.start(userId: _punchInUserId!);

          //       debugPrint('SavePunchInLocationEvent DISPATCHED');
          //     } else {
          //       debugPrint('PUNCH SUCCESS BUT LOCATION DATA NOT AVAILABLE');
          //     }

          //     if (!mounted) {
          //       return;
          //     }

          //     setState(() {
          //       isLoading = false;

          //       _submissionSent = false;
          //     });

          //     AppDialog.show(
          //       context: context,
          //       allowBack: false,
          //       type: DialogType.success,

          //       title: 'Punch In Successful',

          //       message: 'Your punch in has been submitted successfully.',

          //       buttonText: 'OK',

          //       onButtonPressed: () {
          //         Navigator.pop(context, true);
          //       },
          //     );
          //   }
          // },




          // ===========================================================================
          // UPDATED: WEB AND MOBILE PUNCH IN LISTENER
          // ===========================================================================

          listener: (context, state) async {

            // ============================================================
            // VALIDATE SUBMISSION STATUS
            // ============================================================

            if (!mounted ||
                !isLoading ||
                !_submissionSent ||
                _submittedSuccessfully) {
              return;
            }

            debugPrint('======================================');
            debugPrint(
              'PUNCH LISTENER STATUS: ${state.quickAccessStatus}',
            );
            debugPrint('IS WEB: $kIsWeb');
            debugPrint('======================================');

            // ============================================================
            // API SUCCESS
            // ============================================================

            if (state.quickAccessStatus ==
                QuickAccessStatus.punchStatusSuccess) {

              debugPrint('======================================');
              debugPrint('PUNCH API SUCCESS');
              debugPrint('IS WEB: $kIsWeb');
              debugPrint('======================================');

              // ==========================================================
              // NEW: STOP PROGRESS BAR IMMEDIATELY
              // ==========================================================

              setState(() {
                isLoading = false;
                _submissionSent = false;

                // Prevent duplicate Punch In.
                _submittedSuccessfully = true;
              });

              debugPrint('PROGRESS BAR STOPPED');

              // ==========================================================
              // NEW: CHECK SUPPORTED PLATFORM
              // ==========================================================

              final bool supportsMobileTracking =
                  !kIsWeb &&
                  (
                    defaultTargetPlatform == TargetPlatform.android ||
                    defaultTargetPlatform == TargetPlatform.iOS
                  );

              debugPrint(
                'SUPPORTS MOBILE TRACKING: $supportsMobileTracking',
              );

              // ==========================================================
              // ANDROID / IOS ONLY
              // ==========================================================

              if (supportsMobileTracking) {

                debugPrint('MOBILE LOCATION TRACKING STARTED');

                if (_punchInUserId != null &&
                    _punchInPosition != null) {

                  try {

                    // ---------------------------------------------------
                    // EXISTING: SAVE LOCATION TO LOCAL DATABASE
                    // ---------------------------------------------------

                    context.read<QuickAcessBloc>().add(
                      SavePunchInLocationEvent(

                        userId: _punchInUserId!,

                        latitude:
                            _punchInPosition!.latitude.toString(),

                        longitude:
                            _punchInPosition!.longitude.toString(),

                        geoAddress: _punchInAddress,

                        capturedAt:
                            DateTime.now().millisecondsSinceEpoch,

                        accuracy: _punchInPosition!.accuracy,

                        provider: 'gps',
                      ),
                    );

                    debugPrint(
                      'SavePunchInLocationEvent DISPATCHED',
                    );

                    // ---------------------------------------------------
                    // EXISTING: START BACKGROUND LOCATION SERVICE
                    // ---------------------------------------------------

                    await BackgroundLocationService.start(
                      userId: _punchInUserId!,
                    ).timeout(
                      const Duration(seconds: 15),
                    );

                    debugPrint(
                      'BACKGROUND LOCATION SERVICE STARTED',
                    );

                  } catch (e, stackTrace) {

                    // NEW:
                    // Tracking errors should not prevent
                    // the successful attendance message.

                    debugPrint('======================================');
                    debugPrint('BACKGROUND LOCATION ERROR: $e');
                    debugPrint('STACK TRACE: $stackTrace');
                    debugPrint('======================================');
                  }

                } else {

                  debugPrint(
                    'PUNCH SUCCESS BUT LOCATION DATA NOT AVAILABLE',
                  );
                }

              } else {

                // ========================================================
                // NEW: WEB / WINDOWS / MACOS / LINUX
                // ========================================================

                // Skip unsupported native location tracking.

                debugPrint('======================================');
                debugPrint('WEB / DESKTOP PUNCH SUCCESS');
                debugPrint('NATIVE LOCAL LOCATION SAVE SKIPPED');
                debugPrint('NATIVE BACKGROUND SERVICE SKIPPED');
                debugPrint('======================================');
              }

              if (!mounted) return;

              // ==========================================================
              // DISPLAY SUCCESS DIALOG ON ALL PLATFORMS
              // ==========================================================

              debugPrint('DISPLAYING PUNCH SUCCESS DIALOG');

              AppDialog.show(
                context: context,

                allowBack: false,

                type: DialogType.success,

                title: 'Punch In Successful',

                message:
                    'Your punch in has been submitted successfully.',

                buttonText: 'OK',

                onButtonPressed: () {

                  if (!mounted) return;

                  // Keep existing navigation.
                  Navigator.pop(context, true);
                },
              );

              return;
            }

            // ============================================================
            // NEW: API FAILURE HANDLING
            // ============================================================

            if (state.quickAccessStatus ==
                QuickAccessStatus.failure) {

              debugPrint('======================================');
              debugPrint('PUNCH IN API FAILED');
              debugPrint('ERROR: ${state.errorMessage}');
              debugPrint('======================================');

              if (!mounted) return;

              // Stop progress bar on API failure.

              setState(() {
                isLoading = false;
                _submissionSent = false;
                _submittedSuccessfully = false;
              });

              AppDialog.show(
                context: context,

                type: DialogType.error,

                title: 'Punch In Failed',

                message: state.errorMessage ??
                    'Unable to submit punch in. Please try again.',

                buttonText: 'OK',
              );

              return;
            }
          },



          // ===================================================================
          // BUILDER
          // ===================================================================
          builder: (context, vehicleState) {
            final selectedVehicle = _selectedVehicle(vehicleState);

            return Form(
              key: _formKey,

              child: Column(
                children: [
                  // -----------------------------------------------------------
                  // SCROLLABLE CONTENT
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
                          // VEHICLE SECTION
                          // ---------------------------------------------------
                          _compactSectionTitle(
                            icon: Icons.directions_car_filled_rounded,

                            title: 'Vehicle Details',
                          ),

                          SizedBox(height: 8.h),

                          _compactCard(
                            child: Column(
                              children: [
                                _vehicleDropdown(vehicleState),

                                if (selectedVehicle?.openingClosingKm !=
                                    '0') ...[
                                  SizedBox(height: 10.h),

                                  _kmField(
                                    controller: openingKmController,

                                    hintText: 'Opening KM *',

                                    enabled: true,

                                    validator: (value) =>
                                        _validateKm(value, 'Opening KM'),
                                  ),
                                ],

                                SizedBox(height: 10.h),

                                _textField(
                                  controller: routeController,

                                  hintText: 'Enter Route *',

                                  icon: Icons.route_rounded,

                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Please enter route';
                                    }

                                    return null;
                                  },
                                ),

                                SizedBox(height: 10.h),

                                // _textField(
                                //   controller: remarkController,

                                //   hintText: 'Enter Remark',

                                //   icon: Icons.edit_note_rounded,

                                //   maxLines: 1,
                                // ),
                                _buildRemarkCard(),
                              ],
                            ),
                          ),

                          SizedBox(height: 14.h),

                          // ---------------------------------------------------
                          // PHOTO SECTION
                          // ---------------------------------------------------
                          _compactSectionTitle(
                            icon: Icons.photo_camera_rounded,

                            title: 'Verification Photo *',
                          ),

                          SizedBox(height: 8.h),




                          // FormField<bool>(
                          //   initialValue: _uploadedImage != null,

                          //   validator: (_) {
                          //     if (_uploadedImage == null) {
                          //       return 'Please upload an image';
                          //     }

                          //     return null;
                          //   },

                          //   builder: (field) {
                          //     return Column(
                          //       crossAxisAlignment: CrossAxisAlignment.start,

                          //       children: [
                          //         _uploadPhotoCard(),

                          //         if (field.hasError) ...[
                          //           SizedBox(height: 5.h),

                          //           _errorMessage(field.errorText!),
                          //         ],
                          //       ],
                          //     );
                          //   },
                          // ),



                          // UPDATED: CROSS-PLATFORM PHOTO VALIDATION

                          FormField<bool>(
                            initialValue: _hasUploadedImage,

                            validator: (_) {
                              if (!_hasUploadedImage) {
                                if (_hasPreviewImage) {
                                  return 'Please complete photo GPS processing';
                                }

                                return 'Please capture an image';
                              }

                              return null;
                            },

                            builder: (field) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,

                                children: [
                                  _uploadPhotoCard(),

                                  if (field.hasError) ...[
                                    SizedBox(height: 5.h),

                                    _errorMessage(field.errorText!),
                                  ],
                                ],
                              );
                            },
                          ),


                        ],
                      ),
                    ),
                  ),

                  // -----------------------------------------------------------
                  // FIXED BOTTOM SUBMIT
                  // -----------------------------------------------------------
                  _bottomSubmitSection(canSubmit: _canSubmit(selectedVehicle)),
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
        gradient: context.appBackgroundGradient,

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
              Container(
                width: 45.w,

                height: 45.w,

                decoration: BoxDecoration(
                  color: context.appOnPrimary.withValues(alpha: 0.15),

                  borderRadius: BorderRadius.circular(13.r),
                ),

                child: Icon(
                  Icons.fingerprint_rounded,

                  color: context.appOnPrimary,

                  size: 23.sp,
                ),
              ),

              SizedBox(width: 11.w),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      'Ready to start?',

                      style: AppTextStyles.cardTitle.copyWith(
                        color: context.appOnPrimary,
                      ),
                    ),

                    SizedBox(height: 2.h),

                    Text(
                      'Enter trip details and punch in',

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
                      'IN',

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

  Widget _compactSectionTitle({required IconData icon, required String title}) {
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
  // COMPACT CARD
  // ===========================================================================

  Widget _compactCard({required Widget child}) {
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
  // SELECTED VEHICLE
  // ===========================================================================

  VehicleTypeEntity? _selectedVehicle(QuickAccessState state) {
    if (state.vehicleList.isEmpty) {
      return state.selectedVehicle;
    }

    if (selectedVehicleId != null) {
      try {
        return state.vehicleList.firstWhere(
          (vehicle) => vehicle.vehicleTypeId == selectedVehicleId,
        );
      } catch (_) {}
    }

    if (state.selectedVehicle != null) {
      return state.selectedVehicle;
    }

    return state.vehicleList.first;
  }

  // ===========================================================================
  // VEHICLE DROPDOWN
  // ===========================================================================

  Widget _vehicleDropdown(QuickAccessState state) {
    if (state.vehicleList.isNotEmpty && selectedVehicleId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }

        final firstVehicle = state.vehicleList.first;

        setState(() {
          selectedVehicleId = firstVehicle.vehicleTypeId;
        });

        debugPrint(
          'Default vehicle selected: '
          '${firstVehicle.vehicleTypeId}',
        );
      });
    }

    VehicleTypeEntity? selectedVehicle;

    if (selectedVehicleId != null) {
      for (final vehicle in state.vehicleList) {
        if (vehicle.vehicleTypeId == selectedVehicleId) {
          selectedVehicle = vehicle;

          break;
        }
      }
    }

    selectedVehicle ??= state.vehicleList.isNotEmpty
        ? state.vehicleList.first
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        _fieldLabel('Vehicle Type', required: true),

        SizedBox(height: 4.h),

        Container(
          height: 52.h,

          padding: EdgeInsets.symmetric(horizontal: 11.w),

          decoration: BoxDecoration(
            color: context.appInputBackground,

            borderRadius: BorderRadius.circular(13.r),

            border: Border.all(color: context.appBorder),
          ),

          child: Row(
            children: [
              Container(
                width: 34.w,

                height: 34.w,

                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    context.appPrimary.withValues(alpha: 0.1),
                    context.appCard,
                  ),

                  borderRadius: BorderRadius.circular(9.r),
                ),

                child: Icon(
                  Icons.directions_car_filled_outlined,

                  color: context.appPrimary,

                  size: 18.sp,
                ),
              ),

              SizedBox(width: 9.w),

              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedVehicle?.vehicleTypeId,

                    isExpanded: true,

                    borderRadius: BorderRadius.circular(14.r),

                    dropdownColor: context.appCard,

                    hint: Text(
                      'Select Vehicle Type',

                      style: AppTextStyles.inputHint.copyWith(
                        color: context.appSubText,
                      ),
                    ),

                    icon: Icon(
                      Icons.keyboard_arrow_down_rounded,

                      color: context.appSubText,

                      size: 22.sp,
                    ),

                    style: AppTextStyles.inputLabel.copyWith(
                      color: context.appOnCard,
                    ),

                    items: state.vehicleList.map((vehicle) {
                      return DropdownMenuItem<String>(
                        value: vehicle.vehicleTypeId,

                        child: Text(
                          vehicle.vehicleType,

                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),

                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }

                      debugPrint('Vehicle selected from dropdown: $value');

                      setState(() {
                        selectedVehicleId = value;
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
  // KM FIELD
  // ===========================================================================

  Widget _kmField({
    required TextEditingController controller,

    required String hintText,

    required bool enabled,

    required String? Function(String?) validator,
  }) {
    return CustomTextFormField(
      controller: controller,

      hintText: hintText,

      labelText: hintText,

      prefixIcon: Icons.speed_rounded,

      keyboardType: TextInputType.number,

      enabled: enabled,

      validator: enabled ? validator : null,
    );
  }

  // ===========================================================================
  // KM VALIDATION
  // ===========================================================================

  String? _validateKm(String? value, String fieldName) {
    final text = value?.trim() ?? '';

    final km = double.tryParse(text);

    if (text.isEmpty) {
      return '$fieldName is required';
    }

    if (km == null || km < 0) {
      return 'Enter a valid $fieldName';
    }

    return null;
  }

  // ===========================================================================
  // TEXT FIELD
  // ===========================================================================

  Widget _textField({
    required TextEditingController controller,

    required String hintText,

    required IconData icon,

    String? Function(String?)? validator,

    int maxLines = 1,
  }) {
    return CustomTextFormField(
      controller: controller,

      hintText: hintText,

      labelText: hintText,

      prefixIcon: icon,

      maxLines: maxLines,

      validator: validator,
    );
  }

  // ===========================================================================
  // PHOTO CARD
  // ===========================================================================

  // Widget _uploadPhotoCard() {
  //   return Container(
  //     width: double.infinity,

  //     padding: EdgeInsets.all(10.w),

  //     decoration: BoxDecoration(
  //       color: context.appCard,

  //       borderRadius: BorderRadius.circular(16.r),

  //       border: Border.all(color: context.appBorder),

  //       boxShadow: [
  //         BoxShadow(
  //           color: Colors.black.withValues(alpha: 0.025),

  //           blurRadius: 10,

  //           offset: const Offset(0, 3),
  //         ),
  //       ],
  //     ),

  //     child: _uploadedImage == null ? _emptyPhotoView() : _selectedPhotoView(),
  //   );
  // }



  Widget _uploadPhotoCard() {
    return Container(
      width: double.infinity,

      padding: EdgeInsets.all(10.w),

      decoration: BoxDecoration(
        color: context.appCard,

        borderRadius: BorderRadius.circular(16.r),

        border: Border.all(
          color: context.appBorder,
        ),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      // UPDATED: DISPLAY WEB OR MOBILE PREVIEW

      child: _hasPreviewImage
          ? _selectedPhotoView()
          : _isCapturingImage
              ? SizedBox(
                  height: 180.h,
                  child: const Center(
                    child: CircularProgressIndicator(),
                  ),
                )
              : _emptyPhotoView(),
    );
  }





  // ===========================================================================
  // EMPTY PHOTO
  // ===========================================================================

  Widget _emptyPhotoView() {
    return InkWell(
      onTap: _captureImage,

      borderRadius: BorderRadius.circular(13.r),

      child: Container(
        height: 180.h,

        width: double.infinity,

        decoration: BoxDecoration(
          color: context.appInputBackground,

          borderRadius: BorderRadius.circular(13.r),

          border: Border.all(color: context.appBorder),
        ),

        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Container(
              width: 48.w,

              height: 48.w,

              decoration: BoxDecoration(
                color: Color.alphaBlend(
                  context.appPrimary.withValues(alpha: 0.1),
                  context.appCard,
                ),

                borderRadius: BorderRadius.circular(14.r),
              ),

              child: Icon(
                Icons.add_a_photo_rounded,

                color: context.appPrimary,

                size: 23.sp,
              ),
            ),

            SizedBox(width: 12.w),

            Column(
              mainAxisAlignment: MainAxisAlignment.center,

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  'Capture Photo',

                  style: AppTextStyles.listTitle.copyWith(
                    color: context.appOnCard,
                  ),
                ),

                SizedBox(height: 3.h),

                Text(
                  'Tap to open camera',

                  style: AppTextStyles.caption.copyWith(
                    color: context.appSubText,
                  ),
                ),

                SizedBox(height: 6.h),

                Container(
                  padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),

                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      context.appPrimary.withValues(alpha: 0.1),
                      context.appCard,
                    ),

                    borderRadius: BorderRadius.circular(10.r),
                  ),

                  child: Text(
                    'OPEN CAMERA',

                    style: AppTextStyles.badge.copyWith(
                      color: context.appPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // SELECTED PHOTO
  // ===========================================================================



  // Widget _selectedPhotoView() {
  //   return Column(
  //     children: [
  //       Stack(
  //         children: [
          
  //           ClipRRect(
  //             borderRadius: BorderRadius.circular(13.r),
  //             child: Image.file(
  //               _previewImage!,
  //               key: ValueKey(_previewImage!.path),
  //               width: double.infinity,
  //               height: 260.h,
  //               fit: BoxFit.cover,
  //               filterQuality: FilterQuality.high,
  //               alignment: Alignment.center,
  //               gaplessPlayback: false,
  //             ),
  //           ),

  //           Positioned(
  //             top: 8.h,

  //             left: 8.w,

  //             child: Container(
  //               padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),

  //               decoration: BoxDecoration(
  //                 color: Colors.black.withValues(alpha: 0.55),

  //                 borderRadius: BorderRadius.circular(15.r),
  //               ),

  //               child: Row(
  //                 mainAxisSize: MainAxisSize.min,

  //                 children: [
  //                   Icon(
  //                     Icons.check_circle_rounded,

  //                     color: const Color(0xFF7DFFA9),

  //                     size: 13.sp,
  //                   ),

  //                   SizedBox(width: 4.w),

  //                   Text(
  //                     'Photo Added',

  //                     style: AppTextStyles.badge.copyWith(color: Colors.white),
  //                   ),
  //                 ],
  //               ),
  //             ),
  //           ),

  //           Positioned(
  //             top: 8.h,

  //             right: 8.w,

  //             child: InkWell(
  //               onTap: _captureImage,

  //               child: Container(
  //                 width: 32.w,

  //                 height: 32.w,

  //                 decoration: BoxDecoration(
  //                   color: Colors.black.withValues(alpha: 0.55),

  //                   shape: BoxShape.circle,
  //                 ),

  //                 child: Icon(
  //                   Icons.camera_alt_rounded,

  //                   color: Colors.white,

  //                   size: 16.sp,
  //                 ),
  //               ),
  //             ),
  //           ),
  //         ],
  //       ),

  //       SizedBox(height: 7.h),

  //       InkWell(
  //         onTap: _captureImage,

  //         borderRadius: BorderRadius.circular(11.r),

  //         child: Container(
  //           width: double.infinity,

  //           padding: EdgeInsets.symmetric(vertical: 7.h),

  //           decoration: BoxDecoration(
  //             color: Color.alphaBlend(
  //               context.appPrimary.withValues(alpha: 0.1),
  //               context.appCard,
  //             ),

  //             borderRadius: BorderRadius.circular(11.r),
  //           ),

  //           child: Row(
  //             mainAxisAlignment: MainAxisAlignment.center,

  //             children: [
  //               Icon(
  //                 Icons.refresh_rounded,

  //                 color: context.appPrimary,

  //                 size: 16.sp,
  //               ),

  //               SizedBox(width: 5.w),

  //               Text(
  //                 'Retake Photo',

  //                 style: AppTextStyles.labelSmall.copyWith(
  //                   color: context.appPrimary,
  //                 ),
  //               ),
  //             ],
  //           ),
  //         ),
  //       ),
  //     ],
  //   );
  // }



Widget _selectedPhotoView() {
  return Column(
    children: [
      Stack(
        children: [

          // =====================================================
          // UPDATED: WEB AND MOBILE IMAGE PREVIEW
          // =====================================================

          ClipRRect(
            borderRadius: BorderRadius.circular(13.r),

            child: kIsWeb
                ? Image.memory(
                    _webPreviewImage!,

                    key: ValueKey(_webPreviewImage),

                    width: double.infinity,

                    height: 260.h,

                    fit: BoxFit.cover,

                    filterQuality: FilterQuality.high,

                    alignment: Alignment.center,

                    gaplessPlayback: false,

                    errorBuilder: (context, error, stackTrace) {
                      return SizedBox(
                        height: 260.h,
                        child: const Center(
                          child: Text(
                            'Unable to display image',
                          ),
                        ),
                      );
                    },
                  )
                : Image.file(
                    _previewImage!,

                    key: ValueKey(_previewImage!.path),

                    width: double.infinity,

                    height: 260.h,

                    fit: BoxFit.cover,

                    filterQuality: FilterQuality.high,

                    alignment: Alignment.center,

                    gaplessPlayback: false,
                  ),
          ),

          // =====================================================
          // UPDATED: PHOTO STATUS
          // =====================================================

          Positioned(
            top: 8.h,
            left: 8.w,

            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 8.w,
                vertical: 4.h,
              ),

              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),

                borderRadius: BorderRadius.circular(15.r),
              ),

              child: Row(
                mainAxisSize: MainAxisSize.min,

                children: [
                  Icon(
                    _hasUploadedImage
                        ? Icons.check_circle_rounded
                        : Icons.info_outline_rounded,

                    color: _hasUploadedImage
                        ? const Color(0xFF7DFFA9)
                        : Colors.orangeAccent,

                    size: 13.sp,
                  ),

                  SizedBox(width: 4.w),

                  Text(
                    _hasUploadedImage
                        ? 'Photo Added'
                        : _isCapturingImage
                            ? 'Processing GPS...'
                            : 'GPS Processing Failed',

                    style: AppTextStyles.badge.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // =====================================================
          // RETAKE CAMERA BUTTON
          // =====================================================

          Positioned(
            top: 8.h,
            right: 8.w,

            child: InkWell(
              onTap: _isCapturingImage || isLoading
                  ? null
                  : _captureImage,

              child: Container(
                width: 32.w,
                height: 32.w,

                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),

                  shape: BoxShape.circle,
                ),

                child: Icon(
                  Icons.camera_alt_rounded,

                  color: Colors.white,

                  size: 16.sp,
                ),
              ),
            ),
          ),
        ],
      ),

      SizedBox(height: 7.h),

      // =========================================================
      // RETAKE PHOTO
      // =========================================================

      InkWell(
        onTap: _isCapturingImage || isLoading
            ? null
            : _captureImage,

        borderRadius: BorderRadius.circular(11.r),

        child: Container(
          width: double.infinity,

          padding: EdgeInsets.symmetric(vertical: 7.h),

          decoration: BoxDecoration(
            color: Color.alphaBlend(
              context.appPrimary.withValues(alpha: 0.1),
              context.appCard,
            ),

            borderRadius: BorderRadius.circular(11.r),
          ),

          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,

            children: [
              Icon(
                Icons.refresh_rounded,

                color: context.appPrimary,

                size: 16.sp,
              ),

              SizedBox(width: 5.w),

              Text(
                'Retake Photo',

                style: AppTextStyles.labelSmall.copyWith(
                  color: context.appPrimary,
                ),
              ),
            ],
          ),
        ),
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
  // BOTTOM SUBMIT
  // ===========================================================================

  Widget _bottomSubmitSection({required bool canSubmit}) {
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
            onPressed: canSubmit ? _submitPunch : null,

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

                      SizedBox(width: 7.w),

                      Text(
                        'PUNCH IN',

                        style: AppTextStyles.buttonSmall.copyWith(
                          letterSpacing: 0.3,
                        ),
                      ),

                      // SizedBox(width: 6.w),

                      // Icon(Icons.arrow_forward_rounded, size: 17.sp),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
