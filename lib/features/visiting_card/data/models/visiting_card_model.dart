import '../../domain/entities/visiting_card_entity.dart';

class VisitingCardModel extends VisitingCardEntity {
  const VisitingCardModel({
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
  });

  factory VisitingCardModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return VisitingCardModel(
      shopName: json['shop_name']?.toString() ?? '',
      ownerName: json['owner_name']?.toString() ?? '',
      mobileNo: json['mobile_no']?.toString() ?? '',
      alternateMobileNo:
          json['alternate_mobile_no']?.toString() ?? '',
      gstNo: json['gst_no']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      website: json['website']?.toString() ?? '',
      designation: json['designation']?.toString() ?? '',
      rawText: json['raw_text']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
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
    };
  }
}