import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:solufine/features/plant_doctor/data/datasource/plant_openai_service.dart';
import 'package:solufine/features/plant_doctor/domain/entities/plant_ai_config_entity.dart';

import '../../../../core/utility/plant_image_picker.dart';
import '../../domain/entities/crop_disease_entity.dart';
import '../../domain/entities/plant_analysis_type.dart';
import '../../domain/usecases/analyze_plant_usecase.dart';
import 'plant_doctor_event.dart';
import 'plant_doctor_state.dart';

class PlantDoctorBloc extends Bloc<PlantDoctorEvent, PlantDoctorState> {
  final AnalyzePlantUseCase analyzePlantUseCase;

  final PlantImagePicker imagePicker;
  final PlantOpenAiService plantOpenAiService;
  // Prevent old API responses from updating
  // the latest analysis state.
  int _analysisRequestId = 0;
  int _imageGeneration = 0;
  final Map<
    (String, PlantAnalysisType, String, String),
    CropDiseaseResponseEntity
  >
  _results = {};
  final Map<
    (String, PlantAnalysisType, String, String),
    Future<CropDiseaseResponseEntity>
  >
  _inFlight = {};

  PlantDoctorBloc({
    required this.analyzePlantUseCase,
    required this.imagePicker,
    required this.plantOpenAiService,
  }) : super(const PlantDoctorState()) {
    on<SelectPlantTypeEvent>(_selectType);

    on<SelectPlantLanguageEvent>(_selectLanguage);

    on<SelectCropNameEvent>(_onSelectCropName);

    on<PickPlantFromGalleryEvent>((event, emit) => _pickImage(emit, imagePicker.gallery));

    on<CapturePlantImageEvent>((event, emit) => _pickImage(emit, imagePicker.camera));

    // on<AnalysePlantEvent>(_onAnalyze);

    on<ClearPlantDoctorEvent>(_onClear);

    on<GetPlantAiConfigEvent>(_onGetPlantAiConfig);
  }

  void _selectType(SelectPlantTypeEvent event, Emitter<PlantDoctorState> emit) {
    if (state.selectedType == event.type) return;
    _analysisRequestId++;
    emit(state.copyWith(selectedType: event.type, result: '', englishResult: '', products: const [], clearCropDiseaseResponse: true, errorMessage: '', loadingMessage: '', status: state.hasImage ? PlantDoctorStatus.imageSelected : PlantDoctorStatus.initial));
  }

  void _selectLanguage(SelectPlantLanguageEvent event, Emitter<PlantDoctorState> emit) {
    if (state.langType == event.langType) return;
    _analysisRequestId++;
    emit(state.copyWith(langType: event.langType, result: '', englishResult: '', products: const [], clearCropDiseaseResponse: true, errorMessage: '', loadingMessage: '', status: state.hasImage ? PlantDoctorStatus.imageSelected : PlantDoctorStatus.initial));
  }

  Future<void> _pickImage(Emitter<PlantDoctorState> emit, Future<String?> Function() pick) async {
    final requestId = _analysisRequestId;
    try {
      final path = await pick();
      if (emit.isDone || requestId != _analysisRequestId || path == null || path.isEmpty) return;
      _analysisRequestId++;
      _imageGeneration++;
      _results.clear();
      _inFlight.clear();
      emit(state.copyWith(imagePath: path, result: '', englishResult: '', products: const [], clearCropDiseaseResponse: true, errorMessage: '', loadingMessage: '', status: PlantDoctorStatus.imageSelected));
    } catch (e) {
      if (emit.isDone || requestId != _analysisRequestId) return;
      emit(state.copyWith(status: PlantDoctorStatus.failure, errorMessage: _getErrorMessage(e)));
    }
  }
  // ==========================================
  // SELECT ANALYSIS TYPE
  // ==========================================

  // void _onSelectType(
  //   SelectPlantTypeEvent event,
  //   Emitter<PlantDoctorState> emit,
  // ) {
  //   if (state.selectedType == event.type) {
  //     return;
  //   }

  //   _analysisRequestId++;

  //   emit(
  //     state.copyWith(
  //       selectedType: event.type,

  //       result: '',

  //       englishResult: '',

  //       products: const [],

  //       clearCropDiseaseResponse: true,

  //       errorMessage: '',

  //       status: state.imagePath.isEmpty
  //           ? PlantDoctorStatus.initial
  //           : PlantDoctorStatus.imageSelected,
  //     ),
  //   );

  //   // Automatically analyze if required
  //   // information is already available.
  //   _triggerAnalysis();
  // }

  // // ==========================================
  // // SELECT LANGUAGE
  // // ==========================================

  // void _onSelectLanguage(
  //   SelectPlantLanguageEvent event,
  //   Emitter<PlantDoctorState> emit,
  // ) {
  //   if (state.langType == event.langType) {
  //     return;
  //   }

  //   _analysisRequestId++;

  //   emit(
  //     state.copyWith(
  //       langType: event.langType,

  //       result: '',

  //       englishResult: '',

  //       products: const [],

  //       clearCropDiseaseResponse: true,

  //       errorMessage: '',

  //       status: state.imagePath.isEmpty
  //           ? PlantDoctorStatus.initial
  //           : PlantDoctorStatus.imageSelected,
  //     ),
  //   );

  //   _triggerAnalysis();
  // }

  // ==========================================
  // SELECT CROP NAME
  // ==========================================

  void _onSelectCropName(
    SelectCropNameEvent event,
    Emitter<PlantDoctorState> emit,
  ) {
    final cropName = event.cropName.trim();

    if (state.cropName == cropName) {
      return;
    }

    _analysisRequestId++;

    emit(
      state.copyWith(
        cropName: cropName,

        result: '',

        englishResult: '',

        products: const [],

        clearCropDiseaseResponse: true,

        errorMessage: '',

        status: state.imagePath.isEmpty
            ? PlantDoctorStatus.initial
            : PlantDoctorStatus.imageSelected,
      ),
    );

    // Analysis is not automatically triggered
    // while the user is typing a crop name.
  }

  // ==========================================
  // PICK IMAGE FROM GALLERY
  // ==========================================

  // Future<void> _onGallery(
  //   PickPlantFromGalleryEvent event,
  //   Emitter<PlantDoctorState> emit,
  // ) async {
  //   final requestId = _analysisRequestId;

  //   try {
  //     final String? path = await imagePicker.gallery();

  //     if (emit.isDone || requestId != _analysisRequestId) {
  //       return;
  //     }

  //     if (path == null || path.isEmpty) {
  //       return;
  //     }

  //     _analysisRequestId++;

  //     _imageGeneration++;

  //     _results.clear();

  //     _inFlight.clear();

  //     emit(
  //       state.copyWith(
  //         imagePath: path,

  //         result: '',

  //         englishResult: '',

  //         products: const [],

  //         clearCropDiseaseResponse: true,

  //         errorMessage: '',

  //         status: PlantDoctorStatus.imageSelected,
  //       ),
  //     );

  //     _triggerAnalysis();
  //   } catch (e) {
  //     if (emit.isDone || requestId != _analysisRequestId) {
  //       return;
  //     }

  //     emit(
  //       state.copyWith(
  //         status: PlantDoctorStatus.failure,
  //         errorMessage: _getErrorMessage(e),
  //       ),
  //     );
  //   }
  // }

  // ==========================================
  // CAPTURE IMAGE FROM CAMERA
  // ==========================================

  // Future<void> _onCamera(
  //   CapturePlantImageEvent event,
  //   Emitter<PlantDoctorState> emit,
  // ) async {
  //   final requestId = _analysisRequestId;

  //   try {
  //     final String? path = await imagePicker.camera();

  //     if (emit.isDone || requestId != _analysisRequestId) {
  //       return;
  //     }

  //     if (path == null || path.isEmpty) {
  //       return;
  //     }

  //     _analysisRequestId++;

  //     _imageGeneration++;

  //     _results.clear();

  //     _inFlight.clear();

  //     emit(
  //       state.copyWith(
  //         imagePath: path,

  //         result: '',

  //         englishResult: '',

  //         products: const [],

  //         clearCropDiseaseResponse: true,

  //         errorMessage: '',

  //         status: PlantDoctorStatus.imageSelected,
  //       ),
  //     );

  //     _triggerAnalysis();
  //   } catch (e) {
  //     if (emit.isDone || requestId != _analysisRequestId) {
  //       return;
  //     }

  //     emit(
  //       state.copyWith(
  //         status: PlantDoctorStatus.failure,

  //         errorMessage: _getErrorMessage(e),
  //       ),
  //     );
  //   }
  // }

  // ==========================================
  // TRIGGER ANALYSIS EVENT
  // ==========================================

  // void _triggerAnalysis() {
  //   if (isClosed) return;

  //   if (state.imagePath.isEmpty) {
  //     return;
  //   }

  //   if (state.langType.trim().isEmpty) {
  //     return;
  //   }

  //   add(
  //     AnalysePlantEvent(
  //       state.imagePath,
  //       state.selectedType,
  //       state.langType,
  //       state.cropName,
  //     ),
  //   );
  // }

  // ==========================================
  // ANALYZE PLANT API
  // ==========================================

  // Future<void> _onAnalyze(
  //   AnalysePlantEvent event,
  //   Emitter<PlantDoctorState> emit,
  // ) async {
  //   // VALIDATE IMAGE

  //   if (event.imagePath.trim().isEmpty) {
  //     emit(
  //       state.copyWith(
  //         status: PlantDoctorStatus.failure,

  //         clearCropDiseaseResponse: true,

  //         result: '',

  //         englishResult: '',

  //         products: const [],

  //         errorMessage: 'Please select plant image.',
  //       ),
  //     );

  //     return;
  //   }

  //   // VALIDATE LANGUAGE

  //   if (event.langType.trim().isEmpty) {
  //     emit(
  //       state.copyWith(
  //         status: PlantDoctorStatus.failure,

  //         clearCropDiseaseResponse: true,

  //         result: '',

  //         englishResult: '',

  //         products: const [],

  //         errorMessage: 'Please select language.',
  //       ),
  //     );

  //     return;
  //   }

  //   if (state.imagePath != event.imagePath ||
  //       state.selectedType != event.type ||
  //       state.langType != event.langType ||
  //       state.cropName.trim() != event.cropName.trim())
  //     return;
  //   if (state.status == PlantDoctorStatus.loading) {
  //     return;
  //   }

  //   final key = (
  //     event.imagePath,
  //     event.type,
  //     event.langType,
  //     event.cropName.trim(),
  //   );
  //   final cached = _results[key];
  //   if (cached != null) {
  //     final disease = cached.result!;
  //     emit(
  //       state.copyWith(
  //         status: PlantDoctorStatus.success,
  //         cropDiseaseResponse: cached,
  //         result: disease.description,
  //         englishResult: event.langType.toLowerCase() == 'english'
  //             ? disease.description
  //             : '',
  //         products: const [],
  //         errorMessage: '',
  //       ),
  //     );
  //     return;
  //   }
  //   final imageGeneration = _imageGeneration;

  //   final int requestId = ++_analysisRequestId;

  //   // EMIT LOADING STATE

  //   emit(
  //     state.copyWith(
  //       status: PlantDoctorStatus.loading,

  //       imagePath: event.imagePath,

  //       selectedType: event.type,

  //       langType: event.langType,

  //       cropName: event.cropName.trim(),

  //       result: '',

  //       englishResult: '',

  //       products: const [],

  //       clearCropDiseaseResponse: true,

  //       errorMessage: '',
  //     ),
  //   );

  //   try {
  //     debugPrint('========== PLANT ANALYSIS REQUEST ==========');

  //     debugPrint('Image Path: ${event.imagePath}');

  //     debugPrint('Crop Name: ${event.cropName}');

  //     debugPrint('Language: ${event.langType}');

  //     debugPrint('Type: ${event.type.name}');

  //     debugPrint('============================================');

  //     // ========================================
  //     // CALL USE CASE
  //     // ========================================

  //     final future = _inFlight.putIfAbsent(
  //       key,
  //       () => analyzePlantUseCase.analyzePlant(
  //         imagePath: event.imagePath,
  //         type: event.type,
  //         langType: event.langType,
  //         cropName: event.cropName.trim(),
  //       ),
  //     );
  //     late final CropDiseaseResponseEntity response;
  //     try {
  //       response = await future;
  //     } finally {
  //       if (identical(_inFlight[key], future)) {
  //         _inFlight.remove(key);
  //       }
  //     }
  //     if (imageGeneration == _imageGeneration &&
  //         response.status &&
  //         response.result != null) {
  //       _results[key] = response;
  //     }
  //     if (emit.isDone || requestId != _analysisRequestId) {
  //       return;
  //     }

  //     // CHECK API STATUS

  //     if (!response.status) {
  //       emit(
  //         state.copyWith(
  //           status: PlantDoctorStatus.failure,

  //           clearCropDiseaseResponse: true,

  //           errorMessage: response.message.isNotEmpty
  //               ? response.message
  //               : 'Unable to analyze plant.',
  //         ),
  //       );

  //       return;
  //     }

  //     // CHECK ANALYSIS RESULT

  //     final disease = response.result;

  //     if (disease == null) {
  //       emit(
  //         state.copyWith(
  //           status: PlantDoctorStatus.failure,

  //           clearCropDiseaseResponse: true,

  //           errorMessage: 'Plant analysis result not found.',
  //         ),
  //       );

  //       return;
  //     }

  //     // ========================================
  //     // PRINT API RESPONSE
  //     // ========================================

  //     debugPrint('========== PLANT ANALYSIS SUCCESS ==========');

  //     debugPrint('Crop Name: ${disease.cropName}');

  //     debugPrint('Detected: ${disease.detected}');

  //     debugPrint('Disease Name: ${disease.name}');

  //     debugPrint('Confidence: ${disease.confidence}');

  //     debugPrint('Severity: ${disease.severity}');

  //     debugPrint('Description: ${disease.description}');

  //     debugPrint('Symptoms: ${disease.symptoms}');

  //     debugPrint('Solution: ${disease.solution}');

  //     debugPrint('Prevention: ${disease.prevention}');

  //     debugPrint('Language: ${disease.language}');

  //     debugPrint('Type: ${disease.type}');

  //     debugPrint('============================================');

  //     // ========================================
  //     // EMIT SUCCESS STATE
  //     // ========================================

  //     emit(
  //       state.copyWith(
  //         status: PlantDoctorStatus.success,

  //         // COMPLETE NEW API RESPONSE
  //         cropDiseaseResponse: response,

  //         // Existing UI compatibility
  //         result: disease.description,

  //         englishResult: event.langType.toLowerCase() == 'english'
  //             ? disease.description
  //             : '',

  //         // New API does not return products.
  //         products: const [],

  //         errorMessage: '',
  //       ),
  //     );
  //   } catch (e, stackTrace) {
  //     if (emit.isDone || requestId != _analysisRequestId) {
  //       return;
  //     }

  //     debugPrint('========== PLANT ANALYSIS ERROR ==========');

  //     debugPrint('Error: $e');

  //     debugPrintStack(stackTrace: stackTrace);

  //     debugPrint('==========================================');

  //     emit(
  //       state.copyWith(
  //         status: PlantDoctorStatus.failure,

  //         clearCropDiseaseResponse: true,

  //         errorMessage: _getErrorMessage(e),
  //       ),
  //     );
  //   }
  // }

  // ==========================================
  // ERROR MESSAGE
  // ==========================================

  String _getErrorMessage(Object error) {
    return error.toString().replaceFirst('Exception: ', '').trim();
  }

  // ==========================================
  // CLEAR PLANT DOCTOR
  // ==========================================

  void _onClear(ClearPlantDoctorEvent event, Emitter<PlantDoctorState> emit) {
    _analysisRequestId++;

    _imageGeneration++;

    _results.clear();

    _inFlight.clear();

    emit(
      PlantDoctorState(
        selectedType: state.selectedType,

        langType: state.langType,
      ),
    );
  }

  FutureOr<void> _onGetPlantAiConfig(
    GetPlantAiConfigEvent event,
    Emitter<PlantDoctorState> emit,
  ) async {
    // ==========================================================
    // PREVENT MULTIPLE REQUESTS
    // ==========================================================

    if (state.status == PlantDoctorStatus.loading) {
      return;
    }

    // ==========================================================
    // VALIDATE SELECTED IMAGE
    // ==========================================================

    if (state.imagePath.trim().isEmpty) {
      emit(
        state.copyWith(
          status: PlantDoctorStatus.failure,

          errorMessage: 'Please select plant image',

          loadingMessage: '',
        ),
      );

      return;
    }

    // ==========================================================
    // VALIDATE LANGUAGE
    // ==========================================================

    if (state.langType.trim().isEmpty) {
      emit(
        state.copyWith(
          status: PlantDoctorStatus.failure,

          errorMessage: 'Please select language',

          loadingMessage: '',
        ),
      );

      return;
    }

    // ==========================================================
    // CAPTURE CURRENT REQUEST PARAMETERS
    // ==========================================================

    final requestId = ++_analysisRequestId;
    final imagePath = state.imagePath;

    final cropName = state.cropName.trim();

    final language = state.langType;

    final analysisType = state.selectedType.name;

    // ==========================================================
    // INITIAL LOADING STATE
    // ==========================================================

    emit(
      state.copyWith(
        status: PlantDoctorStatus.loading,

        errorMessage: '',

        loadingMessage: 'Connecting to AI...',

        clearAiConfig: true,

        products: [],
      ),
    );

    try {
      // ========================================================
      // STEP 1: GET API KEY FROM BACKEND
      // ========================================================

      final PlantAiConfigResponseEntity configResponse =
          await analyzePlantUseCase.analyzePlantAppSide();

      if (emit.isDone || requestId != _analysisRequestId) return;

      // ========================================================
      // STEP 2: VALIDATE RESPONSE STATUS
      // ========================================================

      if (!configResponse.status) {
        throw Exception(
          configResponse.message.isNotEmpty
              ? configResponse.message
              : 'Unable to fetch AI configuration',
        );
      }

      // ========================================================
      // STEP 3: VALIDATE CONFIGURATION
      // ========================================================

      final config = configResponse.result;

      if (config == null) {
        throw Exception('AI configuration not found');
      }

      if (!config.isValid) {
        throw Exception('Invalid AI configuration');
      }

      // ========================================================
      // STEP 4: UPDATE LOADING MESSAGE
      // ========================================================

      emit(
        state.copyWith(
          status: PlantDoctorStatus.loading,

          loadingMessage: 'Analyzing plant image...',
        ),
      );

      // ========================================================
      // STEP 5: DIRECT OPENAI REQUEST FROM APP
      // ========================================================

      final response = await plantOpenAiService.analyzePlant(
        config: config,

        imagePath: imagePath,

        cropName: cropName,

        language: language,

        analysisType: analysisType,
      );

      if (emit.isDone || requestId != _analysisRequestId) return;

      // ========================================================
      // STEP 6: VALIDATE AI RESPONSE
      // ========================================================

      if (!response.status) {
        throw Exception(
          response.message.isNotEmpty
              ? response.message
              : 'Plant analysis failed',
        );
      }

      if (response.result == null) {
        throw Exception('Plant analysis result not found');
      }

      // ========================================================
      // STEP 7: IGNORE STALE RESULTS
      // ========================================================

      if (state.imagePath != imagePath ||
          state.langType != language ||
          state.selectedType.name != analysisType ||
          state.cropName.trim() != cropName) {
        emit(
          state.copyWith(
            status: state.imagePath.isEmpty
                ? PlantDoctorStatus.initial
                : PlantDoctorStatus.imageSelected,

            loadingMessage: '',

            clearAiConfig: true,
          ),
        );

        return;
      }

      // ========================================================
      // STEP 8: EMIT FINAL SUCCESS STATE
      // ========================================================

      emit(
        state.copyWith(
          status: PlantDoctorStatus.success,

          cropDiseaseResponse: response,

          errorMessage: '',

          loadingMessage: '',

          clearAiConfig: true,
        ),
      );
    } catch (e) {
      if (emit.isDone || requestId != _analysisRequestId) return;

      // ========================================================
      // STEP 9: HANDLE ERROR
      // ========================================================

      final error = e.toString().replaceFirst('Exception: ', '');

      emit(
        state.copyWith(
          status: PlantDoctorStatus.failure,

          errorMessage: error,

          loadingMessage: '',

          clearAiConfig: true,
        ),
      );
    }
  }
}
