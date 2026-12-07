import 'package:equatable/equatable.dart';
import 'package:solufine/features/plant_doctor/domain/entities/disease_product_response_entity.dart';
import 'package:solufine/features/plant_doctor/domain/entities/plant_ai_config_entity.dart';

import '../../domain/entities/crop_disease_entity.dart';
import '../../domain/entities/plant_analysis_type.dart';
import '../../domain/entities/plant_product_entity.dart';

enum PlantDoctorStatus { initial, imageSelected, loading, success, failure }

class PlantDoctorState extends Equatable {
  
  final PlantDoctorStatus status;

  final PlantAnalysisType selectedType;

  final String imagePath;

  final String langType;

  final String cropName;

  final String result;

  final String englishResult;

  final List<PlantProductEntity> products;

  final CropDiseaseResponseEntity? cropDiseaseResponse;

  final PlantAiConfigResponseEntity? plantAiConfigResponse;

   final DiseaseProductResponseEntity? suggestedProductsResponse;
  final Map<String, DiseaseProductResponseEntity> suggestedProductsByCode;

  final String errorMessage;
final String loadingMessage;
  const PlantDoctorState({
    this.status = PlantDoctorStatus.initial,
    this.selectedType = PlantAnalysisType.disease,
    this.imagePath = '',
    this.langType = 'marathi',
    this.cropName = '',
    this.result = '',
    this.englishResult = '',
    this.products = const [],
    this.cropDiseaseResponse,
    this.plantAiConfigResponse,
    this.errorMessage = '',
    this.loadingMessage = '',
    this.suggestedProductsResponse,
    this.suggestedProductsByCode = const {},
  });

  bool get isLoading => status == PlantDoctorStatus.loading;

  bool get isSuccess => status == PlantDoctorStatus.success;

  bool get hasImage => imagePath.isNotEmpty;

  bool get hasResult => cropDiseaseResponse?.result != null;

  PlantDoctorState copyWith({
    PlantDoctorStatus? status,
    PlantAnalysisType? selectedType,
    String? imagePath,
    String? langType,
    String? cropName,
    String? result,
    String? englishResult,
    List<PlantProductEntity>? products,
    CropDiseaseResponseEntity? cropDiseaseResponse,
    bool clearCropDiseaseResponse = false,
    String? errorMessage,
    String? loadingMessage,
    bool clearAiConfig = false,
    DiseaseProductResponseEntity? suggestedProductsResponse,
    Map<String, DiseaseProductResponseEntity>? suggestedProductsByCode,
      
  }) {
    return PlantDoctorState(
      status: status ?? this.status,

      selectedType: selectedType ?? this.selectedType,

      imagePath: imagePath ?? this.imagePath,

      langType: langType ?? this.langType,

      cropName: cropName ?? this.cropName,

      result: result ?? this.result,

      englishResult: englishResult ?? this.englishResult,

      products: products ?? this.products,

      cropDiseaseResponse: clearCropDiseaseResponse
          ? null
          : cropDiseaseResponse ?? this.cropDiseaseResponse,

      errorMessage: errorMessage ?? this.errorMessage,
      loadingMessage: loadingMessage ?? this.loadingMessage,
 
      suggestedProductsResponse: suggestedProductsResponse ?? this.suggestedProductsResponse,
      suggestedProductsByCode: suggestedProductsByCode ?? this.suggestedProductsByCode,
    );
  }

  @override
  List<Object?> get props => [
    status,
    selectedType,
    imagePath,
    langType,
    cropName,
    result,
    englishResult,
    products,
    cropDiseaseResponse,
    plantAiConfigResponse,
    errorMessage,
    loadingMessage,
    suggestedProductsResponse,
    suggestedProductsByCode,
  ];
}
