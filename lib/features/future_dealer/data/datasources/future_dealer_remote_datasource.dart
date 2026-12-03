import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/future_dealer_response_model.dart';

abstract class FutureDealerRemoteDatasource {
  Future<FutureDealerResponseModel> getFutureDealers({
    required double latitude,
    required double longitude,
    required String keyword,
    required double radius,
    String pageToken = '',
  });
}

class FutureDealerRemoteDatasourceImpl
    implements FutureDealerRemoteDatasource {

  final Dio dio;
  final String endpoint;

  FutureDealerRemoteDatasourceImpl({
    required this.dio,
    required this.endpoint,
  });

  // ============================================================
  // GOOGLE PLACES API KEY
  // PASTE YOUR NEW GOOGLE API KEY BELOW
  // DEVELOPMENT TESTING ONLY
  // ============================================================

  static const String _apiKey =
      'AIzaSyAnMix3eBwD_XE4d5lIH7Ji0vPNcGS8em0';

  // ============================================================
  // GOOGLE PLACES FIELD MASK
  // ============================================================

  static const String _fieldMask =
      'places.id,'
      'places.displayName,'
      'places.formattedAddress,'
      'places.nationalPhoneNumber,'
      'places.internationalPhoneNumber,'
      'places.primaryTypeDisplayName,'
      'places.location,'
      'places.rating,'
      'places.userRatingCount,'
      'places.currentOpeningHours.openNow,'
      'places.googleMapsUri,'
      'places.attributions,'
      'nextPageToken';

  // ============================================================
  // GET FUTURE DEALER LIST
  // ============================================================

  @override
  Future<FutureDealerResponseModel> getFutureDealers({
    required double latitude,
    required double longitude,
    required String keyword,
    required double radius,
    String pageToken = '',
  }) async {

    try {

      // ========================================================
      // VALIDATE API KEY
      // ========================================================

      final String apiKey = _apiKey.trim();

      if (apiKey.isEmpty ||
          apiKey == 'PASTE_YOUR_API_KEY_HERE') {

        throw StateError(
          'Please configure Google Places API key.',
        );
      }

      // ========================================================
      // VALIDATE LOCATION
      // ========================================================

      if (!latitude.isFinite ||
          !longitude.isFinite ||
          latitude.abs() > 90 ||
          longitude.abs() > 180) {

        throw Exception(
          'Invalid GPS location.',
        );
      }

      if (!radius.isFinite ||
          radius <= 0 ||
          radius > 50000) {

        throw Exception(
          'Invalid search radius.',
        );
      }

      if (keyword.trim().isEmpty) {

        throw Exception(
          'Search keyword is required.',
        );
      }

      // ========================================================
      // REQUEST PARAMETERS
      // ========================================================

      final Map<String, dynamic> requestData = {

        'textQuery': keyword.trim(),

        'pageSize': 20,

        'languageCode': 'en',

        'regionCode': 'IN',

        'locationBias': {
          'circle': {

            'center': {
              'latitude': latitude,
              'longitude': longitude,
            },

            'radius': radius,
          },
        },

        // PAGINATION

        if (pageToken.isNotEmpty)
          'pageToken': pageToken,
      };

      // ========================================================
      // PRINT API REQUEST
      // ========================================================

      if (kDebugMode) {

        debugPrint(
          '========== FUTURE DEALER API ==========',
        );

        debugPrint('API: $endpoint');

        debugPrint(
          'API KEY AVAILABLE: ${apiKey.isNotEmpty}',
        );

        debugPrint(
          'API KEY LENGTH: ${apiKey.length}',
        );

        debugPrint('KEYWORD: $keyword');

        debugPrint('LATITUDE: $latitude');

        debugPrint('LONGITUDE: $longitude');

        debugPrint('RADIUS: $radius');

        debugPrint(
          'PAGINATION: ${pageToken.isNotEmpty}',
        );

        debugPrint(
          '=======================================',
        );
      }

      // ========================================================
      // GOOGLE PLACES API REQUEST
      // ========================================================

      final response = await dio.post(

        endpoint,

        data: requestData,

        options: Options(

          contentType: Headers.jsonContentType,

          responseType: ResponseType.json,

          receiveTimeout:
              const Duration(seconds: 40),

          headers: {

            'X-Goog-Api-Key': apiKey,

            'X-Goog-FieldMask': _fieldMask,
          },
        ),
      );

      debugPrint(
        'HTTP STATUS: ${response.statusCode}',
      );

      // ========================================================
      // DECODE GOOGLE API RESPONSE
      // ========================================================

      dynamic responseData = response.data;

      if (responseData is String) {

        responseData = jsonDecode(responseData);
      }

      if (responseData is! Map) {

        throw const FormatException(
          'Invalid Google Places API response.',
        );
      }

      final Map<String, dynamic> data =
          Map<String, dynamic>.from(responseData);

      // ========================================================
      // CHECK GOOGLE API ERROR
      // ========================================================

      if (data['error'] is Map) {

        final error = data['error'] as Map;

        throw Exception(
          error['message']?.toString() ??
              'Google Places API error.',
        );
      }

      // ========================================================
      // CHECK RECEIVED SHOP LIST
      // ========================================================

      final places = data['places'];

      if (kDebugMode) {

        debugPrint(
          'GOOGLE RETURNED SHOPS: '
          '${places is List ? places.length : 0}',
        );
      }

      // ========================================================
      // CONVERT RESPONSE INTO MODEL
      // ========================================================

      final FutureDealerResponseModel result =
          FutureDealerResponseModel.fromJson(data);

      // ========================================================
      // PRINT COMPLETE SHOP LIST
      // ========================================================

      if (kDebugMode) {

        debugPrint(
          '========== FUTURE DEALER SUCCESS ==========',
        );

        debugPrint(
          'TOTAL SHOPS: ${result.dealers.length}',
        );

        debugPrint(
          'HAS MORE: ${result.hasMore}',
        );

        for (
          int index = 0;
          index < result.dealers.length;
          index++
        ) {

          final dealer = result.dealers[index];

          debugPrint(
            '----------------------------------------',
          );

          debugPrint(
            'SHOP NO: ${index + 1}',
          );

          debugPrint(
            'PLACE ID: ${dealer.placeId}',
          );

          debugPrint(
            'SHOP NAME: ${dealer.shopName}',
          );

          debugPrint(
            'ADDRESS: ${dealer.address}',
          );

          debugPrint(
            'MOBILE NO: ${dealer.mobileNo}',
          );

          debugPrint(
            'INTERNATIONAL NO: '
            '${dealer.internationalMobileNo}',
          );

          debugPrint(
            'SHOP TYPE: ${dealer.shopType}',
          );

          debugPrint(
            'LATITUDE: ${dealer.latitude}',
          );

          debugPrint(
            'LONGITUDE: ${dealer.longitude}',
          );

          debugPrint(
            'RATING: ${dealer.rating}',
          );

          debugPrint(
            'TOTAL REVIEWS: ${dealer.reviewCount}',
          );

          debugPrint(
            'OPEN NOW: ${dealer.isOpen}',
          );

          debugPrint(
            'GOOGLE MAP URL: ${dealer.googleMapsUrl}',
          );
        }

        debugPrint(
          '========== FUTURE DEALER END ==========',
        );
      }

      return result;

    } on DioException catch (e) {

      // ========================================================
      // HANDLE GOOGLE API ERRORS
      // ========================================================

      final int? statusCode =
          e.response?.statusCode;

      final responseData = e.response?.data;

      String errorMessage =
          e.message ??
              'Unable to fetch future dealers.';

      String errorReason = '';

      // ========================================================
      // GET ACTUAL GOOGLE ERROR MESSAGE
      // ========================================================

      if (responseData is Map) {

        final error = responseData['error'];

        if (error is Map) {

          errorMessage =
              error['message']?.toString() ??
                  errorMessage;

          final details = error['details'];

          if (details is List) {

            for (final item in details) {

              if (item is Map &&
                  item['reason'] != null) {

                errorReason =
                    item['reason'].toString();

                break;
              }
            }
          }
        }
      }

      if (kDebugMode) {

        debugPrint(
          '========== GOOGLE PLACES ERROR ==========',
        );

        debugPrint(
          'HTTP STATUS: $statusCode',
        );

        debugPrint(
          'ERROR REASON: $errorReason',
        );

        debugPrint(
          'ERROR MESSAGE: $errorMessage',
        );

        debugPrint(
          '=========================================',
        );
      }

      // ========================================================
      // HANDLE HTTP STATUS CODES
      // ========================================================

      if (statusCode == 403) {

        throw Exception(
          'Google Places API access denied.\n'
          'Reason: $errorReason\n'
          'Check API key restrictions and billing.\n'
          '$errorMessage',
        );
      }

      if (statusCode == 400) {

        throw Exception(
          'Invalid Google Places request.\n'
          '$errorMessage',
        );
      }

      if (statusCode == 401) {

        throw Exception(
          'Google API authentication failed.\n'
          '$errorMessage',
        );
      }

      if (statusCode == 429) {

        throw Exception(
          'Google Places API quota exceeded. '
          'Please try again later.',
        );
      }

      if (statusCode != null && statusCode >= 500) {

        throw Exception(
          'Google Places server error. '
          'Please try again later.',
        );
      }

      // ========================================================
      // HANDLE NETWORK ERRORS
      // ========================================================

      switch (e.type) {

        case DioExceptionType.connectionTimeout:

        case DioExceptionType.receiveTimeout:

        case DioExceptionType.sendTimeout:

          throw Exception(
            'Connection timeout. Please try again.',
          );

        case DioExceptionType.connectionError:

          throw Exception(
            'Please check your internet connection.',
          );

        case DioExceptionType.cancel:

          throw Exception(
            'Future dealer request cancelled.',
          );

        default:

          throw Exception(errorMessage);
      }

    } catch (e) {

      debugPrint(
        'FUTURE DEALER ERROR: $e',
      );

      rethrow;
    }
  }
}