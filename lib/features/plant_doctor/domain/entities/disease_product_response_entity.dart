import 'package:equatable/equatable.dart';

// ============================================================
// DISEASE PRODUCT RESPONSE ENTITY
// ============================================================

class DiseaseProductResponseEntity extends Equatable {
  final bool status;
  final String message;
  final DiseaseProductResultEntity? result;

  const DiseaseProductResponseEntity({
    required this.status,
    required this.message,
    required this.result,
  });

  @override
  List<Object?> get props => [status, message, result];
}

// ============================================================
// DISEASE PRODUCT RESULT ENTITY
// ============================================================

class DiseaseProductResultEntity extends Equatable {
  final String diseaseId;
  final String diseaseName;
  final String mappingCode;
  final String diseaseCategory;
  final List<DiseaseProductEntity> products;

  const DiseaseProductResultEntity({
    required this.diseaseId,
    required this.diseaseName,
    required this.mappingCode,
    required this.diseaseCategory,
    required this.products,
  });

  @override
  List<Object?> get props => [
    diseaseId,
    diseaseName,
    mappingCode,
    diseaseCategory,
    products,
  ];
}

// ============================================================
// DISEASE PRODUCT ENTITY
// ============================================================

class DiseaseProductEntity extends Equatable {
  final String productId;
  final String productName;
  final String packing;
  final String unit;
  final String productImg;

  const DiseaseProductEntity({
    required this.productId,
    required this.productName,
    required this.packing,
    required this.unit,
    required this.productImg,
  });

  String get packingWithUnit => '$packing $unit'.trim();

  @override
  List<Object?> get props => [
    productId,
    productName,
    packing,
    unit,
    productImg,
  ];
}
