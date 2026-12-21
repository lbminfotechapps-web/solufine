import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/get_expense_categories.dart';
import '../../domain/usecases/submit_running_expense.dart';

import 'running_expense_event.dart';
import 'running_expense_state.dart';

class RunningExpenseBloc
    extends Bloc<RunningExpenseEvent, RunningExpenseState> {

  final GetExpenseCategories getExpenseCategories;

  final SubmitRunningExpense submitRunningExpense;

  RunningExpenseBloc({
    required this.getExpenseCategories,
    required this.submitRunningExpense,
  }) : super(const RunningExpenseState()) {

    on<GetExpenseCategoriesEvent>(
      _onGetExpenseCategories,
    );

    on<SubmitRunningExpenseEvent>(
      _onSubmitRunningExpense,
    );
  }

  // ============================================================
  // GET CATEGORY
  // ============================================================

  Future<void> _onGetExpenseCategories(
    GetExpenseCategoriesEvent event,
    Emitter<RunningExpenseState> emit,
  ) async {

    if (state.categoryStatus ==
        ExpenseCategoryStatus.loading) {
      return;
    }

    emit(
      state.copyWith(
        categoryStatus: ExpenseCategoryStatus.loading,
        categoryMessage: '',
      ),
    );

    try {

      final categories = await getExpenseCategories();

      emit(
        state.copyWith(
          categoryStatus: ExpenseCategoryStatus.success,
          categories: List.unmodifiable(categories),
        ),
      );

    } catch (e) {

      emit(
        state.copyWith(
          categoryStatus: ExpenseCategoryStatus.failure,
          categoryMessage: e.toString()
              .replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  // ============================================================
  // SUBMIT EXPENSE
  // ============================================================

  Future<void> _onSubmitRunningExpense(
    SubmitRunningExpenseEvent event,
    Emitter<RunningExpenseState> emit,
  ) async {

    if (state.submitStatus ==
            ExpenseSubmitStatus.loading ||
        state.submitStatus ==
            ExpenseSubmitStatus.success) {
      return;
    }

    emit(
      state.copyWith(
        submitStatus: ExpenseSubmitStatus.loading,
        submitMessage: '',
      ),
    );

    try {

      final message = await submitRunningExpense(
        event.expense,
      );

      emit(
        state.copyWith(
          submitStatus: ExpenseSubmitStatus.success,
          submitMessage: message,
        ),
      );

    } catch (e) {

      emit(
        state.copyWith(
          submitStatus: ExpenseSubmitStatus.failure,
          submitMessage: e.toString()
              .replaceFirst('Exception: ', ''),
        ),
      );
    }
  }
}