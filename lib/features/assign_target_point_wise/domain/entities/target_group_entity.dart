class TargetGroupEntity {
  final String groupType;
  final String productGroupId;
  final String groupPoints;
  final String pointAssign;
  final String? dispatchAmount;
  final String? returnAmount;
  final String? deductionAmount;

  const TargetGroupEntity({
    required this.groupType,
    required this.productGroupId,
    required this.groupPoints,
    required this.pointAssign,
    this.dispatchAmount,
    this.returnAmount,
    this.deductionAmount,
  });

  double get groupPointsValue {
    return double.tryParse(groupPoints) ?? 0.0;
  }

  TargetGroupEntity copyWith({
    String? groupType,
    String? productGroupId,
    String? groupPoints,
    String? pointAssign,
    String? dispatchAmount,
    String? returnAmount,
    String? deductionAmount,
  }) {
    return TargetGroupEntity(
      groupType: groupType ?? this.groupType,
      productGroupId: productGroupId ?? this.productGroupId,
      groupPoints: groupPoints ?? this.groupPoints,
      pointAssign: pointAssign ?? this.pointAssign,
      dispatchAmount: dispatchAmount ?? this.dispatchAmount,
      returnAmount: returnAmount ?? this.returnAmount,
      deductionAmount: deductionAmount ?? this.deductionAmount,
    );
  }
}
