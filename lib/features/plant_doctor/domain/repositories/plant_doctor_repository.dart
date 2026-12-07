import 'package:solufine/features/plant_doctor/data/models/disease_product_response_model.dart';
import 'package:solufine/features/plant_doctor/domain/entities/crop_disease_entity.dart';
import 'package:solufine/features/plant_doctor/domain/entities/plant_ai_config_entity.dart';

import '../entities/plant_analysis_type.dart';

abstract class PlantDoctorRepository {
  Future<CropDiseaseResponseEntity> analyzePlant({
    required String imagePath,
    required PlantAnalysisType type,
    required String langType,
    required String cropName,
  });
  Future<PlantAiConfigResponseEntity> analyzePlantAppSide();

  Future<DiseaseProductResponseModel> suggestedProducts({
    required String diseaseId,
  });
}
