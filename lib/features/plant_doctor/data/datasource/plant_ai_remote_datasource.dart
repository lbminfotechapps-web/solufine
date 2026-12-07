import 'dart:convert';

import 'package:dio/dio.dart' as Dio;
import 'package:flutter/material.dart';
import 'package:solufine/core/api_constant/api_client.dart';
import 'package:solufine/core/api_constant/dio_client.dart';
import 'package:solufine/features/plant_doctor/data/models/crop_disease_model.dart';
import 'package:solufine/features/plant_doctor/data/models/disease_product_response_model.dart';
import 'package:solufine/features/plant_doctor/data/models/plant_ai_config_model.dart';

import '../../domain/entities/plant_analysis_type.dart';

abstract class PlantAiRemoteDataSource {
  Future<CropDiseaseResponseModel> analyzePlant({
    required String imagePath,
    required PlantAnalysisType type,
    required String langType,
    required String cropName,
  });

  Future<PlantAiConfigResponseModel> analyzePlantAppSide();

  Future<DiseaseProductResponseModel> suggestedProducts({
    required String diseaseId,
  });
}

class PlantAiRemoteDataSourceImpl implements PlantAiRemoteDataSource {
  final DioClient dioClient;

  PlantAiRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<CropDiseaseResponseModel> analyzePlant({
    required String imagePath,
    required PlantAnalysisType type,
    required String langType,
    required String cropName,
  }) async {
    final response = await dioClient.client.post(
      ApiClient.getimagedisese,
      data: Dio.FormData.fromMap({
        'image': await Dio.MultipartFile.fromFile(
          imagePath,
          filename: imagePath.split('/').last,
        ),
        'crop_name': cropName,
        'language': langType,
        'type': type.name,
      }),
      options: Dio.Options(contentType: 'multipart/form-data'),
    );

    print('========== PLANT ANALYSIS API ==========');
    print('Crop Name: $cropName');
    print('Language: $langType');
    print('Type: ${type.name}');
    print('Image Path: $imagePath');
    print('Status Code: ${response.statusCode}');
    print('Response: ${response.data}');
    print('========================================');

    dynamic responseData = response.data;

    // Decode response if API returns a JSON string.
    if (responseData is String) {
      responseData = jsonDecode(responseData);
    }

    // Validate response structure.
    if (responseData is! Map<String, dynamic>) {
      throw Exception('Invalid plant analysis response');
    }

    // Convert complete response into model.
    final responseModel = CropDiseaseResponseModel.fromJson(responseData);

    // Validate API status.
    if (!responseModel.status) {
      throw Exception(
        responseModel.message.isNotEmpty
            ? responseModel.message
            : 'Unable to analyze plant',
      );
    }

    // Validate result.
    if (responseModel.result == null) {
      throw Exception('Plant analysis result not found');
    }

    return responseModel;
  }

  @override
  Future<PlantAiConfigResponseModel> analyzePlantAppSide() async {
    final response = await dioClient.client.post(ApiClient.openiAiKey);

    dynamic responseData = response.data;

    if (responseData is String) {
      responseData = jsonDecode(responseData);
    }

    if (responseData is! Map<String, dynamic>) {
      throw Exception('Invalid AI configuration response');
    }

    final responseModel = PlantAiConfigResponseModel.fromJson(responseData);

    if (!responseModel.status) {
      throw Exception(
        responseModel.message.isNotEmpty
            ? responseModel.message
            : 'Unable to fetch AI configuration',
      );
    }

    if (responseModel.result == null) {
      throw Exception('AI configuration not found');
    }

    if (!responseModel.result!.isValid) {
      throw Exception('Invalid AI configuration');
    }

    debugPrint('========== PLANT AI CONFIG ==========');
    debugPrint('Status: ${responseModel.status}');
    debugPrint('Model: ${responseModel.result!.model}');
    debugPrint('Max Tokens: ${responseModel.result!.maxOutputTokens}');
    debugPrint('=====================================');

    return responseModel;
  }

  @override
  Future<DiseaseProductResponseModel> suggestedProducts({
    required String diseaseId,
  }) async {
    final response = await dioClient.client.post(
      ApiClient.getdiseaseproducts,
      data: Dio.FormData.fromMap({'mapping_code': diseaseId}),
    );

    print('========== SUGGESTED PRODUCTS API ==========');
    print('Disease ID: $diseaseId');

    print('Status Code: ${response.statusCode}');
    print('Response: ${response.data}');
    print('========================================');

    dynamic responseData = response.data;

    // Decode response if API returns a JSON string.
    if (responseData is String) {
      responseData = jsonDecode(responseData);
    }

    // Validate response structure.
    if (responseData is! Map<String, dynamic>) {
      throw Exception('Invalid plant analysis response');
    }

    // Convert complete response into model.
    final responseModel = DiseaseProductResponseModel.fromJson(responseData);

    // Validate API status.
    if (!responseModel.status) {
      throw Exception(
        responseModel.message.isNotEmpty
            ? responseModel.message
            : 'Unable to fetch suggested products',
      );
    }

    // Validate result.
    if (responseModel.result == null) {
      throw Exception('Suggested products result not found');
    }

    return responseModel;
  }
}
