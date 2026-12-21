import '../entities/expense_category_entity.dart';
import '../entities/running_expense_entity.dart';
import '../entities/running_expense_list_entity.dart';
import '../entities/running_expense_query.dart';

abstract class RunningExpenseRepository {

  Future<List<ExpenseCategoryEntity>>
      getExpenseCategories();

  Future<List<RunningExpenseListEntity>>
      getRunningExpenseList({
    required RunningExpenseQuery query,
    required int startLimit,
  });

  Future<String> submitRunningExpense(
    RunningExpenseEntity expense,
  );

  // NEW

  Future<String> updateExpenseStatus({
    required String userId,
    required String expenseId,
    required String expenseStatus,
  });
}