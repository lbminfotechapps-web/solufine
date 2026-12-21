import '../../domain/entities/running_expense_entity.dart';

abstract class RunningExpenseEvent {
  const RunningExpenseEvent();
}

class GetExpenseCategoriesEvent
    extends RunningExpenseEvent {

  const GetExpenseCategoriesEvent();
}

class SubmitRunningExpenseEvent
    extends RunningExpenseEvent {

  final RunningExpenseEntity expense;

  const SubmitRunningExpenseEvent({
    required this.expense,
  });
}