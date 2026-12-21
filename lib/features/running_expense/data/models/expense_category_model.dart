import '../../domain/entities/expense_category_entity.dart';

class ExpenseCategoryModel extends ExpenseCategoryEntity {

  const ExpenseCategoryModel({
    required super.expenseId,
    required super.expenseName,
    super.expenseImage,
  });

  factory ExpenseCategoryModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return ExpenseCategoryModel(
      expenseId:
          json['fld_exp_id']?.toString().trim() ?? '',

      expenseName:
          json['fld_exp_name']?.toString().trim() ?? '',

      expenseImage:
          json['fld_img']?.toString().trim() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fld_exp_id': expenseId,
      'fld_exp_name': expenseName,
      'fld_img': expenseImage,
    };
  }
}