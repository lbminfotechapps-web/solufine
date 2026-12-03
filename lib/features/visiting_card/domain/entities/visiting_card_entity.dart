import 'package:equatable/equatable.dart';

class VisitingCardEntity extends Equatable {
  final String shopName;
  final String ownerName;
  final String mobileNo;
  final String alternateMobileNo;
  final String gstNo;
  final String email;
  final String address;
  final String website;
  final String designation;
  final String rawText;

  const VisitingCardEntity({
    this.shopName = '',
    this.ownerName = '',
    this.mobileNo = '',
    this.alternateMobileNo = '',
    this.gstNo = '',
    this.email = '',
    this.address = '',
    this.website = '',
    this.designation = '',
    this.rawText = '',
  });

  @override
  List<Object?> get props => [
    shopName,
    ownerName,
    mobileNo,
    alternateMobileNo,
    gstNo,
    email,
    address,
    website,
    designation,
    rawText,
  ];
}