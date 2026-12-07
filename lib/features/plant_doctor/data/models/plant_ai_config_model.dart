import '../../domain/entities/plant_ai_config_entity.dart';

class PlantAiConfigResponseModel extends PlantAiConfigResponseEntity {
  const PlantAiConfigResponseModel({
    required super.status,
    required super.message,
    required super.result,
  });

  factory PlantAiConfigResponseModel.fromJson(Map<String, dynamic> json) {
    return PlantAiConfigResponseModel(
      status: json['status'] == true,

      message: json['message']?.toString() ?? '',

      result: json['result'] is Map
          ? PlantAiConfigModel.fromJson(
              Map<String, dynamic>.from(json['result']),
            )
          : null,
    );
  }
}

class PlantAiConfigModel extends PlantAiConfigEntity {
  const PlantAiConfigModel({
    required super.apiKey,
    required super.model,
    required super.maxOutputTokens,
    required super.imageDetail,
  });

  factory PlantAiConfigModel.fromJson(Map<String, dynamic> json) {
    return PlantAiConfigModel(
      apiKey: json['api_key']?.toString() ?? '',

      model: json['model']?.toString() ?? 'gpt-6-luna',

      maxOutputTokens:
          int.tryParse(json['max_output_tokens']?.toString() ?? '') ?? 1500,

      imageDetail: json['image_detail']?.toString() ?? 'high',
    );
  }
}
