import 'package:equatable/equatable.dart';

import '../../domain/entities/expense_category_entity.dart';

enum ExpenseCategoryStatus {
  initial,
  loading,
  success,
  failure,
}

enum ExpenseSubmitStatus {
  initial,
  loading,
  success,
  failure,
}

class RunningExpenseState extends Equatable {

  final ExpenseCategoryStatus categoryStatus;
  final ExpenseSubmitStatus submitStatus;

  final List<ExpenseCategoryEntity> categories;

  final String categoryMessage;
  final String submitMessage;

  const RunningExpenseState({
    this.categoryStatus = ExpenseCategoryStatus.initial,
    this.submitStatus = ExpenseSubmitStatus.initial,
    this.categories = const [],
    this.categoryMessage = '',
    this.submitMessage = '',
  });

  RunningExpenseState copyWith({
    ExpenseCategoryStatus? categoryStatus,
    ExpenseSubmitStatus? submitStatus,
    List<ExpenseCategoryEntity>? categories,
    String? categoryMessage,
    String? submitMessage,
  }) {
    return RunningExpenseState(

      categoryStatus:
          categoryStatus ?? this.categoryStatus,

      submitStatus:
          submitStatus ?? this.submitStatus,

      categories:
          categories ?? this.categories,

      categoryMessage:
          categoryMessage ?? this.categoryMessage,

      submitMessage:
          submitMessage ?? this.submitMessage,
    );
  }

  @override
  List<Object?> get props => [
        categoryStatus,
        submitStatus,
        categories,
        categoryMessage,
        submitMessage,
      ];
}