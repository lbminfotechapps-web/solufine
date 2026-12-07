import '../../domain/entities/disease_product_response_entity.dart';

// ============================================================
// DISEASE PRODUCT RESPONSE MODEL
// ============================================================

class DiseaseProductResponseModel extends DiseaseProductResponseEntity {
  const DiseaseProductResponseModel({
    required super.status,
    required super.message,
    required super.result,
  });

  factory DiseaseProductResponseModel.fromJson(Map<String, dynamic> json) {
    return DiseaseProductResponseModel(
      status: json['status'] == true,

      message: json['message']?.toString() ?? '',

      result: json['result'] is Map
          ? DiseaseProductResultModel.fromJson(
              Map<String, dynamic>.from(json['result']),
            )
          : null,
    );
  }
}

// ============================================================
// DISEASE PRODUCT RESULT MODEL
// ============================================================

class DiseaseProductResultModel extends DiseaseProductResultEntity {
  const DiseaseProductResultModel({
    required super.diseaseId,
    required super.diseaseName,
    required super.mappingCode,
    required super.diseaseCategory,
    required super.products,
  });

  factory DiseaseProductResultModel.fromJson(Map<String, dynamic> json) {
    return DiseaseProductResultModel(
      diseaseId: json['disease_id']?.toString() ?? '',

      diseaseName: json['disease_name']?.toString() ?? '',

      mappingCode: json['mapping_code']?.toString() ?? '',

      diseaseCategory: json['disease_category']?.toString() ?? '',

      products: json['products'] is List
          ? (json['products'] as List)
                .whereType<Map>()
                .map(
                  (item) => DiseaseProductModel.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : <DiseaseProductModel>[],
    );
  }
}

// ============================================================
// DISEASE PRODUCT MODEL
// ============================================================

class DiseaseProductModel extends DiseaseProductEntity {
  const DiseaseProductModel({
    required super.productId,
    required super.productName,
    required super.packing,
    required super.unit,
    required super.productImg,
  });

  factory DiseaseProductModel.fromJson(Map<String, dynamic> json) {
    return DiseaseProductModel(
      productId: json['fld_product_id']?.toString() ?? '',

      productName: json['fld_product_name']?.toString() ?? '',

      packing: json['fld_packing']?.toString() ?? '',

      unit: json['fld_unit']?.toString() ?? '',

      productImg: json['fld_product_path']?.toString() ?? '',
    );
  }
}
