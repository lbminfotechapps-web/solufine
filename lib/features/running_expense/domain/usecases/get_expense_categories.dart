import '../entities/expense_category_entity.dart';
import '../repositories/running_expense_repository.dart';

class GetExpenseCategories {
  final RunningExpenseRepository repository;

  GetExpenseCategories(this.repository);

  Future<List<ExpenseCategoryEntity>> call() {
    return repository.getExpenseCategories();
  }
}