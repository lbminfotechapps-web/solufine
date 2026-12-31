class NearbyDealer {
  final String dealerId;
  final String dealerName;
  final String mobileNo;
  final String address;

  final double latitude;
  final double longitude;
  final double definedRadius;
  final double outletDistance;

  const NearbyDealer({
    required this.dealerId,
    required this.dealerName,
    required this.mobileNo,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.definedRadius,
    required this.outletDistance,
  });

  factory NearbyDealer.fromJson(
    Map<String, dynamic> json,
  ) {
    return NearbyDealer(
      dealerId:
          json['fld_outlet_id']?.toString() ?? '',

      dealerName:
          json['fld_outlet_name']?.toString() ?? '',

      mobileNo:
          json['fld_outletper_mobile']?.toString() ?? '',

      address:
          json['fld_outlet_address']?.toString() ?? '',

      latitude: double.tryParse(
            json['fld_latitude']?.toString() ?? '',
          ) ??
          double.nan,

      longitude: double.tryParse(
            json['fld_longitude']?.toString() ?? '',
          ) ??
          double.nan,

      definedRadius: double.tryParse(
            json['definedRadius']?.toString() ?? '',
          ) ??
          0,

      outletDistance: double.tryParse(
            json['outletDistance']?.toString() ?? '',
          ) ??
          double.infinity,
    );
  }

  // VALID DEALER LOCATION

  bool get isValidLocation {
    return latitude.isFinite &&
        longitude.isFinite &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180 &&
        !(latitude == 0 && longitude == 0);
  }

  // CHECK DEALER WITHIN RADIUS

  bool get isNearby {
    return dealerId.isNotEmpty &&
        isValidLocation &&
        definedRadius.isFinite &&
        definedRadius > 0 &&
        outletDistance.isFinite &&
        outletDistance >= 0 &&
        outletDistance <= definedRadius;
  }

  double get distanceInMeters {
    return outletDistance * 1000;
  }

  double get radiusInMeters {
    return definedRadius * 1000;
  }
}