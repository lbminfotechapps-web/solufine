import 'package:flutter/foundation.dart';

import '../../domain/entities/future_dealer_response_entity.dart';
import 'future_dealer_model.dart';

class FutureDealerResponseModel
    extends FutureDealerResponseEntity {

  const FutureDealerResponseModel({
    required super.dealers,
    required super.nextPageToken,
  });

  factory FutureDealerResponseModel.fromJson(
    Map<String, dynamic> json,
  ) {

    // ============================================================
    // GOOGLE API ERROR CHECK
    // ============================================================

    if (json['error'] is Map) {
      final error = json['error'] as Map;

      throw Exception(
        error['message']?.toString() ??
            'Google Places API error',
      );
    }

    // ============================================================
    // GET DEALER LIST
    // ============================================================

    final result =
        json['places'] ??
        json['result'] ??
        [];

    if (result is! List) {
      throw const FormatException(
        'Invalid future dealer response',
      );
    }

    debugPrint(
      '========== FUTURE DEALER RESPONSE ==========',
    );

    debugPrint('RECEIVED SHOPS: ${result.length}');

    // ============================================================
    // CONVERT JSON TO MODEL
    // ============================================================

    final List<FutureDealerModel> dealers = result
        .whereType<Map>()
        .map(
          (item) => FutureDealerModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .where(
          (dealer) => dealer.placeId.isNotEmpty,
        )
        .toList();

    // ============================================================
    // PAGINATION
    // ============================================================

    final String nextPageToken =
        json['nextPageToken']?.toString() ?? '';

    debugPrint(
      'PARSED SHOPS: ${dealers.length}',
    );

    debugPrint(
      'HAS MORE SHOPS: ${nextPageToken.isNotEmpty}',
    );

    debugPrint(
      '============================================',
    );

    return FutureDealerResponseModel(
      dealers: dealers,
      nextPageToken: nextPageToken,
    );
  }
}