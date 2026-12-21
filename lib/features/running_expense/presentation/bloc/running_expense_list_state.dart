import '../../domain/entities/running_expense_list_entity.dart';
import '../../domain/entities/running_expense_query.dart';

abstract class RunningExpenseListState {
  const RunningExpenseListState();
}

class RunningExpenseListInitial
    extends RunningExpenseListState {
  const RunningExpenseListInitial();
}

class RunningExpenseListLoading
    extends RunningExpenseListState {
  const RunningExpenseListLoading();
}

class RunningExpenseListSuccess
    extends RunningExpenseListState {
  final List<RunningExpenseListEntity> expenses;

  final RunningExpenseQuery query;

  final bool hasMore;

  final bool isLoadingMore;

  final int nextOffset;

  final String paginationError;

  const RunningExpenseListSuccess({
    required this.expenses,
    required this.query,
    required this.nextOffset,
    this.hasMore = true,
    this.isLoadingMore = false,
    this.paginationError = '',
  });

  RunningExpenseListSuccess copyWith({
    List<RunningExpenseListEntity>? expenses,
    RunningExpenseQuery? query,
    bool? hasMore,
    bool? isLoadingMore,
    int? nextOffset,
    String? paginationError,
  }) {
    return RunningExpenseListSuccess(
      expenses: expenses ?? this.expenses,

      query: query ?? this.query,

      hasMore: hasMore ?? this.hasMore,

      isLoadingMore:
          isLoadingMore ?? this.isLoadingMore,

      nextOffset:
          nextOffset ?? this.nextOffset,

      paginationError:
          paginationError ?? this.paginationError,
    );
  }
}

class RunningExpenseListError
    extends RunningExpenseListState {
  final String message;

  const RunningExpenseListError(this.message);
}