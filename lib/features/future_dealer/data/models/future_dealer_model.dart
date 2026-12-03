import '../../domain/entities/future_dealer_entity.dart';

class FutureDealerModel extends FutureDealerEntity {
  const FutureDealerModel({
    required super.placeId,
    required super.shopName,
    required super.address,
    required super.mobileNo,
    required super.internationalMobileNo,
    required super.shopType,
    required super.latitude,
    required super.longitude,
    required super.rating,
    required super.reviewCount,
    required super.isOpen,
    required super.googleMapsUrl,
    super.distance,
    super.attributions,
  });

  factory FutureDealerModel.fromJson(
    Map<String, dynamic> json,
  ) {

    final displayName =
        json['displayName'] as Map?;

    final location =
        json['location'] as Map?;

    final primaryType =
        json['primaryTypeDisplayName'] as Map?;

    final openingHours =
        json['currentOpeningHours'] as Map?;

    return FutureDealerModel(

      placeId:
          json['id']?.toString() ?? '',

      shopName:
          displayName?['text']?.toString() ?? '',

      address:
          json['formattedAddress']?.toString() ?? '',

      mobileNo:
          json['nationalPhoneNumber']?.toString() ?? '',

      internationalMobileNo:
          json['internationalPhoneNumber']
              ?.toString() ??
          '',

      shopType:
          primaryType?['text']?.toString() ?? 'Shop',

      latitude:
          double.tryParse(
            location?['latitude']?.toString() ?? '',
          ) ??
          double.nan,

      longitude:
          double.tryParse(
            location?['longitude']?.toString() ?? '',
          ) ??
          double.nan,

      rating:
          double.tryParse(
            json['rating']?.toString() ?? '',
          ),

      reviewCount:
          int.tryParse(
            json['userRatingCount']?.toString() ?? '',
          ) ??
          0,

      isOpen:
          openingHours?['openNow'] is bool
              ? openingHours!['openNow'] as bool
              : null,

      googleMapsUrl:
          json['googleMapsUri']?.toString() ?? '',

      attributions:
          (json['attributions'] as List? ?? [])
              .whereType<Map>()
              .map((item) {
                return <String, String>{
                  'provider':
                      item['provider']?.toString() ?? '',
                  'providerUri':
                      item['providerUri']?.toString() ?? '',
                };
              })
              .toList(),
    );
  }
}