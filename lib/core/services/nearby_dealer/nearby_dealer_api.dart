import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:solufine/core/api_constant/api_client.dart';
import 'package:solufine/core/api_constant/dio_client.dart';

// CHANGE THESE TWO IMPORT PATHS
// AS PER YOUR EXISTING PROJECT STRUCTURE.


import 'nearby_dealer_model.dart';

class NearbyDealerApi {
  final Dio _dio = DioClient().client;

  Future<List<NearbyDealer>> getNearbyDealers({
    required String userId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      // ============================================
      // VALIDATE USER ID
      // ============================================

      if (userId.trim().isEmpty) {
        throw Exception('Login user not available');
      }

      // ============================================
      // VALIDATE CURRENT LOCATION
      // ============================================

      if (!latitude.isFinite ||
          !longitude.isFinite ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180 ||
          (latitude == 0 && longitude == 0)) {
        throw Exception('Invalid current location');
      }

      // ============================================
      // REQUEST PARAMETERS
      // ============================================

      final params = {
        'user_id': userId,
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
      };

      debugPrint(
        'NEARBY DEALER PARAMETERS: $params',
      );

      // ============================================
      // API CALL USING EXISTING DIO CLIENT
      // ============================================

      final response = await _dio.post(
        ApiClient.getNearByOutlets,
        data: params,
        options: Options(
          contentType:
              Headers.formUrlEncodedContentType,
        ),
      );

      // ============================================
      // PARSE RESPONSE
      // ============================================

      final dynamic data = response.data is String
          ? jsonDecode(response.data)
          : response.data;

      if (data is! Map) {
        throw Exception('Invalid API response');
      }

      final status = data['status'];

      final isSuccess =
          status == true ||
          status == 1 ||
          status.toString().toLowerCase() == 'true' ||
          status.toString() == '1';

      if (!isSuccess) {
        throw Exception(
          data['message']?.toString() ??
              'Nearby dealer API failed',
        );
      }

      final result = data['result'];

      if (result is! List) {
        throw Exception('Invalid dealer list');
      }

      // ============================================
      // CONVERT RESPONSE TO MODEL
      // ============================================

      final allDealers = result
          .whereType<Map>()
          .map(
            (item) => NearbyDealer.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList();

      // ============================================
      // FILTER ONLY NEARBY DEALERS
      // ============================================

      final nearbyDealers = allDealers
          .where((dealer) => dealer.isNearby)
          .toList();

      // NEAREST DEALER FIRST

      nearbyDealers.sort(
        (a, b) => a.outletDistance.compareTo(
          b.outletDistance,
        ),
      );

      debugPrint('==============================');

      debugPrint(
        'TOTAL DEALERS: ${allDealers.length}',
      );

      debugPrint(
        'NEARBY DEALERS: ${nearbyDealers.length}',
      );

      debugPrint('==============================');

      return nearbyDealers;
    } on DioException catch (e) {
      debugPrint(
        'NEARBY DEALER DIO ERROR: ${e.message}',
      );

      rethrow;
    } catch (e) {
      debugPrint('NEARBY DEALER ERROR: $e');

      rethrow;
    }
  }
}