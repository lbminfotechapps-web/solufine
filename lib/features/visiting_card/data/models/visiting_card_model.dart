// import '../../domain/entities/visiting_card_entity.dart';

// class VisitingCardModel extends VisitingCardEntity {
//   const VisitingCardModel({
//     super.shopName,
//     super.ownerName,
//     super.mobileNo,
//     super.alternateMobileNo,
//     super.gstNo,
//     super.email,
//     super.address,
//     super.website,
//     super.designation,
//     super.rawText,
//   });

//   factory VisitingCardModel.fromJson(
//     Map<String, dynamic> json,
//   ) {
//     return VisitingCardModel(
//       shopName: json['shop_name']?.toString() ?? '',
//       ownerName: json['owner_name']?.toString() ?? '',
//       mobileNo: json['mobile_no']?.toString() ?? '',
//       alternateMobileNo:
//           json['alternate_mobile_no']?.toString() ?? '',
//       gstNo: json['gst_no']?.toString() ?? '',
//       email: json['email']?.toString() ?? '',
//       address: json['address']?.toString() ?? '',
//       website: json['website']?.toString() ?? '',
//       designation: json['designation']?.toString() ?? '',
//       rawText: json['raw_text']?.toString() ?? '',
//     );
//   }

//   Map<String, dynamic> toJson() {
//     return {
//       'shop_name': shopName,
//       'owner_name': ownerName,
//       'mobile_no': mobileNo,
//       'alternate_mobile_no': alternateMobileNo,
//       'gst_no': gstNo,
//       'email': email,
//       'address': address,
//       'website': website,
//       'designation': designation,
//       'raw_text': rawText,
//     };
//   }
// }


import '../../domain/entities/visiting_card_entity.dart';

class VisitingCardModel extends VisitingCardEntity {
  const VisitingCardModel({
    super.detected,
    super.cardType,
    super.shopName,
    super.ownerName,
    super.mobileNo,
    super.alternateMobileNo,
    super.gstNo,
    super.email,
    super.address,
    super.website,
    super.designation,
    super.rawText,
    super.uncertainFields,
    super.requiresReview,
  });

  static String _readText(dynamic value) {
    if (value is! String) return '';

    return value.trim();
  }

  factory VisitingCardModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return VisitingCardModel(
      detected: json['detected'] == true,

      cardType: _readText(json['card_type']),

      shopName: _readText(json['shop_name']),

      ownerName: _readText(json['owner_name']),

      mobileNo: _readText(json['mobile_no']),

      alternateMobileNo:
          _readText(json['alternate_mobile_no']),

      gstNo: _readText(json['gst_no']).toUpperCase(),

      email: _readText(json['email']),

      // Preserve complete address.
      address: _readText(json['address']),

      website: _readText(json['website']),

      designation: _readText(json['designation']),

      rawText: _readText(json['raw_text']),

      uncertainFields: List<String>.unmodifiable(
        json['uncertain_fields'] is List
            ? (json['uncertain_fields'] as List)
                .whereType<String>()
            : <String>[],
      ),

      requiresReview: json['requires_review'] != false,
    );
  }

  factory VisitingCardModel.fromEntity(
    VisitingCardEntity entity,
  ) {
    return VisitingCardModel(
      detected: entity.detected,
      cardType: entity.cardType,
      shopName: entity.shopName,
      ownerName: entity.ownerName,
      mobileNo: entity.mobileNo,
      alternateMobileNo: entity.alternateMobileNo,
      gstNo: entity.gstNo,
      email: entity.email,
      address: entity.address,
      website: entity.website,
      designation: entity.designation,
      rawText: entity.rawText,
      uncertainFields: entity.uncertainFields,
      requiresReview: entity.requiresReview,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'detected': detected,
      'card_type': cardType,
      'shop_name': shopName,
      'owner_name': ownerName,
      'mobile_no': mobileNo,
      'alternate_mobile_no': alternateMobileNo,
      'gst_no': gstNo,
      'email': email,
      'address': address,
      'website': website,
      'designation': designation,
      'raw_text': rawText,
      'uncertain_fields': uncertainFields,
      'requires_review': requiresReview,
    };
  }
}