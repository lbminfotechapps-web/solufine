import '../entities/running_expense_entity.dart';
import '../repositories/running_expense_repository.dart';

class SubmitRunningExpense {
  final RunningExpenseRepository repository;

  SubmitRunningExpense(this.repository);

  Future<String> call(RunningExpenseEntity expense) {
    return repository.submitRunningExpense(expense);
  }
}