import '../../domain/entities/target_group_entity.dart';

class TargetGroupModel extends TargetGroupEntity {
  const TargetGroupModel({
    required super.groupType,
    required super.productGroupId,
    required super.groupPoints,
    required super.pointAssign,
    super.dispatchAmount,
    super.returnAmount,
    super.deductionAmount,
  });

  factory TargetGroupModel.fromJson(Map<String, dynamic> json) {
    return TargetGroupModel(
      groupType: json['fld_group_type']?.toString() ?? '',

      productGroupId: json['fld_product_group_id']?.toString() ?? '',

      groupPoints: json['fld_group_points']?.toString() ?? '0',
      pointAssign: json['fld_group_points_assign']?.toString() ?? '0',
      dispatchAmount: json['fld_dispatch_amt']?.toString() ?? '',
      returnAmount: json['fld_return_amt']?.toString() ?? '',
      deductionAmount: json['fld_deduction_amt']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fld_group_type': groupType,

      'fld_product_group_id': productGroupId,

      'fld_group_points': groupPoints,
    };
  }
}
