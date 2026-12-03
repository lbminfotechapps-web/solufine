class FutureDealerEntity {
  final String placeId;
  final String shopName;
  final String address;
  final String mobileNo;
  final String internationalMobileNo;
  final String shopType;

  final double latitude;
  final double longitude;

  final double? rating;
  final int reviewCount;
  final bool? isOpen;

  final String googleMapsUrl;

  final double distance;

  final List<Map<String, String>> attributions;

  const FutureDealerEntity({
    required this.placeId,
    required this.shopName,
    required this.address,
    required this.mobileNo,
    required this.internationalMobileNo,
    required this.shopType,
    required this.latitude,
    required this.longitude,
    required this.rating,
    required this.reviewCount,
    required this.isOpen,
    required this.googleMapsUrl,
    this.distance = 0,
    this.attributions = const [],
  });

  FutureDealerEntity copyWith({
    double? distance,
  }) {
    return FutureDealerEntity(
      placeId: placeId,
      shopName: shopName,
      address: address,
      mobileNo: mobileNo,
      internationalMobileNo: internationalMobileNo,
      shopType: shopType,
      latitude: latitude,
      longitude: longitude,
      rating: rating,
      reviewCount: reviewCount,
      isOpen: isOpen,
      googleMapsUrl: googleMapsUrl,
      distance: distance ?? this.distance,
      attributions: attributions,
    );
  }
}