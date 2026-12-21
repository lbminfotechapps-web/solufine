import '../repositories/running_expense_repository.dart';

class UpdateRunningExpenseStatus {

  final RunningExpenseRepository repository;

  UpdateRunningExpenseStatus(
    this.repository,
  );

  Future<String> call({
    required String userId,
    required String expenseId,
    required String expenseStatus,
  }) {
    return repository.updateExpenseStatus(
      userId: userId,
      expenseId: expenseId,
      expenseStatus: expenseStatus,
    );
  }
}