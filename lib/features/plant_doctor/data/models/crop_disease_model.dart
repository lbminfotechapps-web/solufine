import '../../domain/entities/crop_disease_entity.dart';

class CropDiseaseModel extends CropDiseaseEntity {
  const CropDiseaseModel({
    required super.cropName,
    required super.detected,
    required super.name,
    required super.confidence,
    required super.severity,
    required super.description,
    required super.symptoms,
    required super.solution,
    required super.prevention,
    required super.type,
    required super.language,
    super.assessmentStatus,
    super.mappingCodes,
  });

  factory CropDiseaseModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return CropDiseaseModel(
      cropName: json['crop_name']?.toString() ?? '',

      detected: json['detected'] == true ||
          json['detected']?.toString() == 'true' ||
          json['detected']?.toString() == '1',

      name: json['name']?.toString() ?? '',

      confidence: double.tryParse(
            json['confidence']?.toString() ?? '0',
          )?.round() ??
          0,

      severity: json['severity']?.toString() ?? '',

      description: json['description']?.toString() ?? '',

      symptoms: _parseStringList(json['symptoms']),

      solution: _parseStringList(json['solution']),

      prevention: _parseStringList(json['prevention']),

      type: json['type']?.toString() ?? '',

      language: json['language']?.toString() ?? '',
      assessmentStatus: json['assessment_status']?.toString() ?? '',
      mappingCodes: _parseStringList(json['mapping_codes']),
    );
  }

  static List<String> _parseStringList(dynamic value) {
    if (value is List) {
      return value
          .where((item) => item != null)
          .map((item) => item.toString())
          .toList();
    }

    return [];
  }

  Map<String, dynamic> toJson() {
    return {
      'crop_name': cropName,
      'detected': detected,
      'name': name,
      'confidence': confidence,
      'severity': severity,
      'description': description,
      'symptoms': symptoms,
      'solution': solution,
      'prevention': prevention,
      'type': type,
      'language': language,
      'assessment_status': assessmentStatus,
      'mapping_codes': mappingCodes,
    };
  }
}




class CropDiseaseResponseModel
    extends CropDiseaseResponseEntity {

  const CropDiseaseResponseModel({
    required super.status,
    required super.message,
    required super.type,
    required super.result,
  });

  factory CropDiseaseResponseModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final resultJson = json['result'];

    final CropDiseaseModel? result =
        resultJson is Map
            ? CropDiseaseModel.fromJson(
                Map<String, dynamic>.from(resultJson),
              )
            : null;

    return CropDiseaseResponseModel(
      status: json['status'] == true ||
          json['status']?.toString() == 'true' ||
          json['status']?.toString() == '1',

      message: json['message']?.toString() ?? '',

      type: json['type']?.toString() ??
          result?.type ??
          '',

      result: result,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'message': message,
      'type': type,
      'result': result is CropDiseaseModel
          ? (result as CropDiseaseModel).toJson()
          : null,
    };
  }
}