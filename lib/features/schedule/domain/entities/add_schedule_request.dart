class AddScheduleDetail {
  final String productName;
  final String cropId;
  final String productType;
  final String productQty;
  final String unit;
  final String waterQty;
  final String waterUnit;
  final String remark;
  final DateTime scheduleDate;

  const AddScheduleDetail({
    required this.productName,
    required this.cropId,
    required this.productType,
    required this.productQty,
    required this.unit,
    required this.waterQty,
    required this.waterUnit,
    this.remark = '',
    required this.scheduleDate,
  });

  Map<String, dynamic> toJson() {
    return {
      'productName': productName.trim(),
      'cropId': cropId.trim(),
      'productType': productType.trim(),
      'productQty': productQty.trim(),
      'unit': unit.trim(),
      'waterQty': waterQty.trim(),
      'waterUnit': waterUnit.trim(),
      'remark': remark.trim(),
      'date':
          '${scheduleDate.year.toString().padLeft(4, '0')}-${scheduleDate.month.toString().padLeft(2, '0')}-${scheduleDate.day.toString().padLeft(2, '0')}',
    };
  }
}

class AddScheduleRequest {
  final String empId;
  final String plotId;
  final String farmerId;
  final DateTime scheduleDate;
  final List<AddScheduleDetail> details;
  final List<String> dealerIds;

  const AddScheduleRequest({
    required this.empId,
    required this.plotId,
    required this.farmerId,
    required this.scheduleDate,
    required this.details,
    this.dealerIds = const [],
  });

  Map<String, dynamic> toJson() {
    final day = scheduleDate.day.toString().padLeft(2, '0');
    final month = scheduleDate.month.toString().padLeft(2, '0');

    return {
      'empId': empId.trim(),
      'plotId': plotId.trim(),
      'farmerId': farmerId.trim(),
      'dealerIds': dealerIds,
      'scheduleDate': '$day-$month-${scheduleDate.year}',
      'details': details.map((detail) => detail.toJson()).toList(),
      'remark': details
          .map((detail) => detail.remark.trim())
          .where((remark) => remark.isNotEmpty)
          .join('\n'),
    };
  }
}

class AddScheduleResult {
  final bool status;
  final String message;
  final Map<String, dynamic> rawResponse;

  const AddScheduleResult({
    required this.status,
    required this.message,
    required this.rawResponse,
  });
}
