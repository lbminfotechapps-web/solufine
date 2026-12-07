import 'package:equatable/equatable.dart';

class CropDiseaseEntity extends Equatable {
  final String cropName;
  final bool detected;
  final String name;
  final int confidence;
  final String severity;
  final String description;
  final List<String> symptoms;
  final List<String> solution;
  final List<String> prevention;
  final String type;
  final String language;

  const CropDiseaseEntity({
    required this.cropName,
    required this.detected,
    required this.name,
    required this.confidence,
    required this.severity,
    required this.description,
    required this.symptoms,
    required this.solution,
    required this.prevention,
    required this.type,
    required this.language,
  });

  @override
  List<Object?> get props => [
    cropName,
    detected,
    name,
    confidence,
    severity,
    description,
    symptoms,
    solution,
    prevention,
    type,
    language,
  ];
}

class CropDiseaseResponseEntity extends Equatable {
  final bool status;
  final String message;
  final String type;
  final CropDiseaseEntity? result;

  const CropDiseaseResponseEntity({
    required this.status,
    required this.message,
    required this.type,
    required this.result,
  });

  @override
  List<Object?> get props => [status, message, type, result];
}
