import 'package:equatable/equatable.dart';

class ExpenseCategoryEntity extends Equatable {
  final String expenseId;
  final String expenseName;
  final String expenseImage;

  const ExpenseCategoryEntity({
    required this.expenseId,
    required this.expenseName,
    this.expenseImage = '',
  });

  bool get hasImage =>
      expenseImage.trim().isNotEmpty;

  @override
  List<Object?> get props => [
        expenseId,
        expenseName,
        expenseImage,
      ];
}