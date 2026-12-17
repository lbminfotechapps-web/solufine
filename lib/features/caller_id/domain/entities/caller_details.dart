class CallerDetails {
  final String id;
  final String name;
  final String mobile;
  final String address;
  final String type;
  final String source;
  final String contactPerson;

  const CallerDetails({
    this.id = '',
    required this.name,
    required this.mobile,
    this.address = '',
    this.type = '',
    this.source = '',
    this.contactPerson = '',
  });

  factory CallerDetails.unknown(String mobile) {
    return CallerDetails(
      name: mobile.isEmpty
          ? 'Number unavailable'
          : mobile,
      mobile: mobile,
      type: 'Unidentified Caller',
      source: 'Android Call Information',
    );
  }

  factory CallerDetails.fromJson(
    Map<String, dynamic> json,
  ) {
    return CallerDetails(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      source: json['source']?.toString() ?? '',
      contactPerson:
          json['contact_person']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'mobile': mobile,
      'address': address,
      'type': type,
      'source': source,
      'contact_person': contactPerson,
    };
  }
}

// Normalize Indian mobile numbers for local matching.
String normalizeCallerNumber(String mobile) {
  final digits = mobile.replaceAll(
    RegExp(r'[^0-9]'),
    '',
  );

  if (digits.length == 14 &&
      digits.startsWith('0091')) {
    return digits.substring(4);
  }

  if (digits.length == 12 &&
      digits.startsWith('91')) {
    return digits.substring(2);
  }

  if (digits.length == 11 &&
      digits.startsWith('0')) {
    return digits.substring(1);
  }

  return digits;
}