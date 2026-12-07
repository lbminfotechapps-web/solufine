import 'package:solufine/features/plant_doctor/data/models/disease_product_response_model.dart';
import 'package:solufine/features/plant_doctor/domain/entities/crop_disease_entity.dart';
import 'package:solufine/features/plant_doctor/domain/entities/plant_ai_config_entity.dart';

import '../entities/plant_analysis_type.dart';

import '../repositories/plant_doctor_repository.dart';

class AnalyzePlantUseCase {
  final PlantDoctorRepository repository;

  AnalyzePlantUseCase(this.repository);

  Future<CropDiseaseResponseEntity> analyzePlant({
    required String imagePath,
    required PlantAnalysisType type,
    required String langType,
    required String cropName,
  }) async {
    return repository.analyzePlant(
      imagePath: imagePath,
      type: type,
      langType: langType,
      cropName: cropName,
    );
  }

  Future<PlantAiConfigResponseEntity> analyzePlantAppSide() {
    return repository.analyzePlantAppSide();
  }

  Future<DiseaseProductResponseModel> suggestedProducts({
    required String diseaseId,
  }) {
    return repository.suggestedProducts(diseaseId: diseaseId);
  }
}
