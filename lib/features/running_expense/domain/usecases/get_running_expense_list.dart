import '../entities/running_expense_list_entity.dart';
import '../entities/running_expense_query.dart';
import '../repositories/running_expense_repository.dart';

class GetRunningExpenseList {
  final RunningExpenseRepository repository;

  GetRunningExpenseList(this.repository);

  Future<List<RunningExpenseListEntity>> call({
    required RunningExpenseQuery query,
    required int startLimit,
  }) {
    return repository.getRunningExpenseList(
      query: query,
      startLimit: startLimit,
    );
  }
}