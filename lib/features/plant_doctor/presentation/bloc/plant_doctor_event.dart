import 'package:equatable/equatable.dart';

import '../../domain/entities/plant_analysis_type.dart';

abstract class PlantDoctorEvent extends Equatable {
  const PlantDoctorEvent();

  @override
  List<Object?> get props => [];
}

// SELECT ANALYSIS TYPE

class SelectPlantTypeEvent extends PlantDoctorEvent {
  final PlantAnalysisType type;

  const SelectPlantTypeEvent(this.type);

  @override
  List<Object?> get props => [type];
}

// SELECT LANGUAGE

class SelectPlantLanguageEvent extends PlantDoctorEvent {
  final String langType;

  const SelectPlantLanguageEvent(this.langType);

  @override
  List<Object?> get props => [langType];
}

// SELECT CROP NAME

class SelectCropNameEvent extends PlantDoctorEvent {
  final String cropName;

  const SelectCropNameEvent(this.cropName);

  @override
  List<Object?> get props => [cropName];
}

// PICK IMAGE FROM GALLERY

class PickPlantFromGalleryEvent extends PlantDoctorEvent {
  const PickPlantFromGalleryEvent();
}

// CAPTURE IMAGE FROM CAMERA

class CapturePlantImageEvent extends PlantDoctorEvent {
  const CapturePlantImageEvent();
}

// ANALYZE PLANT

// class AnalysePlantEvent extends PlantDoctorEvent {
//   final String imagePath;
//   final PlantAnalysisType type;
//   final String langType;
//   final String cropName;

//   const AnalysePlantEvent(
//     this.imagePath,
//     this.type,
//     this.langType,
//     this.cropName,
//   );

//   @override
//   List<Object?> get props => [
//         imagePath,
//         type,
//         langType,
//         cropName,
//       ];
// }

// CLEAR PLANT DOCTOR

class ClearPlantDoctorEvent extends PlantDoctorEvent {
  const ClearPlantDoctorEvent();
}

class GetPlantAiConfigEvent extends PlantDoctorEvent {
  const GetPlantAiConfigEvent();
}

class GetSuggestedProductsEvent extends PlantDoctorEvent {
  final String diseaseId;

  const GetSuggestedProductsEvent(this.diseaseId);

  @override
  List<Object?> get props => [diseaseId];
}
