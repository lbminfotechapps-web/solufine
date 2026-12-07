import 'dart:async';

import 'package:flutter/material.dart';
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

    on<PickPlantFromGalleryEvent>(
      (event, emit) => _pickImage(emit, imagePicker.gallery),
    );

    on<CapturePlantImageEvent>(
      (event, emit) => _pickImage(emit, imagePicker.camera),
    );

    // on<AnalysePlantEvent>(_onAnalyze);

    on<ClearPlantDoctorEvent>(_onClear);

    on<GetPlantAiConfigEvent>(_onGetPlantAiConfig);

    on<GetSuggestedProductsEvent>(_onGetSuggestedProducts);
  }

  void _selectType(SelectPlantTypeEvent event, Emitter<PlantDoctorState> emit) {
    if (state.selectedType == event.type) return;
    _analysisRequestId++;
    final cached =
        _results[(
          state.imagePath,
          event.type,
          state.langType,
          state.cropName.trim(),
        )];
    emit(
      state.copyWith(
        selectedType: event.type,
        result: '',
        englishResult: '',
        products: const [],
        cropDiseaseResponse: cached,
        clearCropDiseaseResponse: cached == null,
        errorMessage: '',
        loadingMessage: '',
        status: cached != null
            ? PlantDoctorStatus.success
            : (state.hasImage
                  ? PlantDoctorStatus.imageSelected
                  : PlantDoctorStatus.initial),
      ),
    );
  }

  void _selectLanguage(
    SelectPlantLanguageEvent event,
    Emitter<PlantDoctorState> emit,
  ) {
    if (state.langType == event.langType) return;
    _analysisRequestId++;
    _imageGeneration++;
    _results.clear();
    _inFlight.clear();
    emit(
      state.copyWith(
        langType: event.langType,
        result: '',
        englishResult: '',
        products: const [],
        clearCropDiseaseResponse: true,
        errorMessage: '',
        loadingMessage: '',
        status: state.hasImage
            ? PlantDoctorStatus.imageSelected
            : PlantDoctorStatus.initial,
      ),
    );
  }

  Future<void> _pickImage(
    Emitter<PlantDoctorState> emit,
    Future<String?> Function() pick,
  ) async {
    final requestId = _analysisRequestId;
    try {
      final path = await pick();
      if (emit.isDone ||
          requestId != _analysisRequestId ||
          path == null ||
          path.isEmpty)
        return;
      _analysisRequestId++;
      _imageGeneration++;
      _results.clear();
      _inFlight.clear();
      emit(
        state.copyWith(
          imagePath: path,
          result: '',
          englishResult: '',
          products: const [],
          clearCropDiseaseResponse: true,
          errorMessage: '',
          loadingMessage: '',
          status: PlantDoctorStatus.imageSelected,
        ),
      );
    } catch (e) {
      if (emit.isDone || requestId != _analysisRequestId) return;
      emit(
        state.copyWith(
          status: PlantDoctorStatus.failure,
          errorMessage: _getErrorMessage(e),
        ),
      );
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
    if (state.status == PlantDoctorStatus.loading) return;
    if (state.imagePath.trim().isEmpty || state.langType.trim().isEmpty) {
      emit(
        state.copyWith(
          status: PlantDoctorStatus.failure,
          errorMessage: state.imagePath.trim().isEmpty
              ? 'Please select plant image'
              : 'Please select language',
          loadingMessage: '',
        ),
      );
      return;
    }

    final key = (
      state.imagePath,
      state.selectedType,
      state.langType,
      state.cropName.trim(),
    );
    final requestId = ++_analysisRequestId;
    final cached = _results[key];
    if (cached != null) {
      emit(
        state.copyWith(
          status: PlantDoctorStatus.success,
          cropDiseaseResponse: cached,
          errorMessage: '',
          loadingMessage: '',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: PlantDoctorStatus.loading,
        errorMessage: '',
        loadingMessage: 'Analyzing plant image...',
        clearAiConfig: true,
        products: const [],
      ),
    );
    try {
      final generation = _imageGeneration;
      var future = _inFlight[key];
      if (future == null) {
        future = _analyze(key);
        _inFlight[key] = future;
      }
      final activeFuture = future;
      late final CropDiseaseResponseEntity response;
      try {
        response = await activeFuture;
      } finally {
        if (identical(_inFlight[key], activeFuture)) _inFlight.remove(key);
      }
      if (generation == _imageGeneration &&
          response.status &&
          response.result != null) {
        _results[key] = response;
      }
      if (emit.isDone || requestId != _analysisRequestId) return;
      emit(
        state.copyWith(
          status: PlantDoctorStatus.success,
          cropDiseaseResponse: response,
          errorMessage: '',
          loadingMessage: '',
          clearAiConfig: true,
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('Plant analysis failed: $e');
      debugPrintStack(stackTrace: stackTrace);
      if (emit.isDone || requestId != _analysisRequestId) return;
      emit(
        state.copyWith(
          status: PlantDoctorStatus.failure,
          errorMessage: _getErrorMessage(e),
          loadingMessage: '',
          clearAiConfig: true,
        ),
      );
    }
  }

  Future<CropDiseaseResponseEntity> _analyze(
    (String, PlantAnalysisType, String, String) key,
  ) async {
    final PlantAiConfigResponseEntity configResponse = await analyzePlantUseCase
        .analyzePlantAppSide();
    if (!configResponse.status) {
      throw Exception(
        configResponse.message.isNotEmpty
            ? configResponse.message
            : 'Unable to fetch AI configuration',
      );
    }
    final config = configResponse.result;
    if (config == null || !config.isValid)
      throw Exception('Invalid AI configuration');
    final response = await plantOpenAiService.analyzePlant(
      config: config,
      imagePath: key.$1,
      analysisType: key.$2.name,
      language: key.$3,
      cropName: key.$4,
    );
    if (!response.status || response.result == null) {
      throw Exception(
        response.message.isNotEmpty
            ? response.message
            : 'Plant analysis result not found',
      );
    }
    return response;
  }

  FutureOr<void> _onGetSuggestedProducts(
    GetSuggestedProductsEvent event,
    Emitter<PlantDoctorState> emit,
  ) async {
    final code = event.diseaseId.trim();
    final analysis = state.cropDiseaseResponse;
    if (code.isEmpty || analysis?.result?.mappingCodes.contains(code) != true ||
        state.suggestedProductsByCode.containsKey(code)) return;
    try {
      final response = await analyzePlantUseCase.suggestedProducts(diseaseId: code);
      if (emit.isDone || !identical(state.cropDiseaseResponse, analysis)) return;
      if (response.status) {
        emit(state.copyWith(suggestedProductsByCode: {
          ...state.suggestedProductsByCode,
          code: response,
        }));
      } else {
        debugPrint('Unable to load suggested products: ${response.message}');
      }
    } catch (e) {
      debugPrint('Unable to load suggested products: $e');
    }
  }
}