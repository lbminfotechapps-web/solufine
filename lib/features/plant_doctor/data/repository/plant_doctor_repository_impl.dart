import 'package:solufine/features/plant_doctor/data/models/disease_product_response_model.dart';
import 'package:solufine/features/plant_doctor/domain/entities/crop_disease_entity.dart';
import 'package:solufine/features/plant_doctor/domain/entities/plant_ai_config_entity.dart';

import 'package:solufine/features/plant_doctor/domain/entities/plant_analysis_type.dart';

import '../../domain/repositories/plant_doctor_repository.dart';

import '../datasource/plant_ai_remote_datasource.dart';
import '../datasource/plant_product_remote_datasource.dart';

class PlantDoctorRepositoryImpl implements PlantDoctorRepository {
  final PlantAiRemoteDataSource aiRemoteDataSource;

  final PlantProductRemoteDataSource productRemoteDataSource;

  PlantDoctorRepositoryImpl({
    required this.aiRemoteDataSource,
    required this.productRemoteDataSource,
  });

  @override
  Future<CropDiseaseResponseEntity> analyzePlant({
    required String imagePath,
    required PlantAnalysisType type,
    required String langType,
    required String cropName,
  }) {
    return aiRemoteDataSource.analyzePlant(
      imagePath: imagePath,
      type: type,
      langType: langType,
      cropName: cropName,
    );
  }

  @override
  Future<PlantAiConfigResponseEntity> analyzePlantAppSide() {
    return aiRemoteDataSource.analyzePlantAppSide();
  }

  @override
  Future<DiseaseProductResponseModel> suggestedProducts({
    required String diseaseId,
  }) {
    return aiRemoteDataSource.suggestedProducts(diseaseId: diseaseId);
  }
}
