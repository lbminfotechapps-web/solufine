import 'package:equatable/equatable.dart';

class PlantAiConfigResponseEntity extends Equatable {
  final bool status;
  final String message;
  final PlantAiConfigEntity? result;

  const PlantAiConfigResponseEntity({
    required this.status,
    required this.message,
    required this.result,
  });

  @override
  List<Object?> get props => [
    status,
    message,
    result,
  ];
}

class PlantAiConfigEntity extends Equatable {
  final String apiKey;
  final String model;
  final int maxOutputTokens;
  final String imageDetail;


  const PlantAiConfigEntity({
    required this.apiKey,
    required this.model,
    required this.maxOutputTokens,
    required this.imageDetail,

  });

  bool get isValid =>
      apiKey.trim().isNotEmpty &&
      model.trim().isNotEmpty;

  @override
  List<Object?> get props => [
    apiKey,
    model,
    maxOutputTokens,
    imageDetail,

  ];

  @override
  bool get stringify => false;
}