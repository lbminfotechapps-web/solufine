import 'package:solufine/features/dealer/data/models/DealerListModel.dart';

enum DealerCallerStatus {
  registered,
  unregistered,
  lookupFailed,
  multipleMatches,
  numberUnavailable,
}

class DealerCallerData {
  final DealerCallerStatus status;

  final String dealerId;
  final String mobile;
  final String shopName;
  final String dealerName;
  final String address;
  final String lastCall;
  final String lastVisit;
  final String direction;
  final String message;

  const DealerCallerData({
    required this.status,
    required this.mobile,
    this.dealerId = '',
    this.shopName = '',
    this.dealerName = '',
    this.address = '',
    this.lastCall = '',
    this.lastVisit = '',
    this.direction = 'unknown',
    this.message = '',
  });

  bool get isRegistered =>
      status == DealerCallerStatus.registered;

  bool get isUnregistered =>
      status == DealerCallerStatus.unregistered;

  factory DealerCallerData.fromDealer({
    required DealerListModel dealer,
    required String mobile,
    required String direction,
  }) {
    return DealerCallerData(
      status: DealerCallerStatus.registered,

      dealerId: dealer.outletId.toString(),

      shopName: dealer.outletName,

      dealerName: dealer.outletPerson,

      mobile: mobile,

      address: dealer.outletAddress,

      lastCall: dealer.lastDateTime ?? '',

      lastVisit: dealer.lastVisitDateTime ?? '',

      direction: direction,
    );
  }

  factory DealerCallerData.fromJson(
    Map<String, dynamic> json,
  ) {
    return DealerCallerData(
      status: DealerCallerStatus.values.firstWhere(
        (item) => item.name == json['status'],
        orElse: () => DealerCallerStatus.lookupFailed,
      ),

      dealerId: json['dealer_id']?.toString() ?? '',

      mobile: json['mobile']?.toString() ?? '',

      shopName: json['shop_name']?.toString() ?? '',

      dealerName: json['dealer_name']?.toString() ?? '',

      address: json['address']?.toString() ?? '',

      lastCall: json['last_call']?.toString() ?? '',

      lastVisit: json['last_visit']?.toString() ?? '',

      direction: json['direction']?.toString() ?? 'unknown',

      message: json['message']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status.name,
      'dealer_id': dealerId,
      'mobile': mobile,
      'shop_name': shopName,
      'dealer_name': dealerName,
      'address': address,
      'last_call': lastCall,
      'last_visit': lastVisit,
      'direction': direction,
      'message': message,
    };
  }
}

// ==========================================
// REGISTRATION PREFILL MODEL
// ==========================================

class DealerRegistrationPrefill {
  final String mobile;
  final String shopName;
  final String dealerName;
  final String address;

  const DealerRegistrationPrefill({
    required this.mobile,
    this.shopName = '',
    this.dealerName = '',
    this.address = '',
  });

  factory DealerRegistrationPrefill.fromCaller(
    DealerCallerData caller,
  ) {
    return DealerRegistrationPrefill(
      mobile: normalizeDealerMobile(caller.mobile),
      shopName: caller.shopName,
      dealerName: caller.dealerName,
      address: caller.address,
    );
  }
}

// ==========================================
// NORMALIZE INDIAN PHONE NUMBERS
// ==========================================

// String normalizeDealerMobile(String? value) {
//   var number = (value ?? '')
//       .trim()
//       .replaceFirst(RegExp(r'^tel:'), '')
//       .replaceAll(RegExp(r'[\s()-]'), '');

//   if (number.startsWith('+91') &&
//       number.length == 13) {
//     number = number.substring(3);
//   } else if (number.startsWith('0091') &&
//       number.length == 14) {
//     number = number.substring(4);
//   } else if (number.startsWith('91') &&
//       number.length == 12) {
//     number = number.substring(2);
//   } else if (number.startsWith('0') &&
//       number.length == 11) {
//     number = number.substring(1);
//   }

//   if (!RegExp(r'^[1-9][0-9]{9}$').hasMatch(number)) {
//     return '';
//   }

//   return number;
// }


String normalizeDealerMobile(String? value) {
  String number = (value ?? '').trim();

  number = number.replaceFirst(
    RegExp(r'^tel:', caseSensitive: false),
    '',
  );

  number = number.replaceAll(
    RegExp(r'[\s()-]'),
    '',
  );

  if (number.startsWith('+91') &&
      number.length == 13) {

    number = number.substring(3);

  } else if (number.startsWith('0091') &&
      number.length == 14) {

    number = number.substring(4);

  } else if (number.startsWith('91') &&
      number.length == 12) {

    number = number.substring(2);

  } else if (number.startsWith('0') &&
      number.length == 11) {

    number = number.substring(1);
  }

  if (!RegExp(r'^[1-9][0-9]{9}$').hasMatch(number)) {
    return '';
  }

  return number;
}