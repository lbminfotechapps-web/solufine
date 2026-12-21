import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/running_expense_list_entity.dart';
import '../../domain/usecases/get_running_expense_list.dart';

import 'running_expense_list_event.dart';
import 'running_expense_list_state.dart';

class RunningExpenseListBloc extends Bloc<
    RunningExpenseListEvent,
    RunningExpenseListState> {

  final GetRunningExpenseList getRunningExpenseList;

  int _requestId = 0;

  List<RunningExpenseListEntity>? _lastPage;

  RunningExpenseListBloc({
    required this.getRunningExpenseList,
  }) : super(const RunningExpenseListInitial()) {

    on<GetRunningExpenseListEvent>(
      _onGetRunningExpenseList,
    );
  }

  // ============================================================
  // GET RUNNING EXPENSE LIST
  // ============================================================

  Future<void> _onGetRunningExpenseList(
    GetRunningExpenseListEvent event,
    Emitter<RunningExpenseListState> emit,
  ) async {

    RunningExpenseListSuccess? previousState;

    int? requestId;

    try {

      // ========================================================
      // LOAD MORE / PAGINATION
      // ========================================================

      if (event.loadMore) {

        final currentState = state;

        if (currentState is! RunningExpenseListSuccess) {
          return;
        }

        if (currentState.isLoadingMore ||
            !currentState.hasMore ||
            currentState.query != event.query) {
          return;
        }

        previousState = currentState;

        requestId = ++_requestId;

        emit(
          currentState.copyWith(
            isLoadingMore: true,
            paginationError: '',
          ),
        );

      } else {

        // ======================================================
        // INITIAL LOAD / REFRESH / FILTER / SEARCH
        // ======================================================

        requestId = ++_requestId;

        _lastPage = null;

        emit(
          const RunningExpenseListLoading(),
        );
      }

      // ========================================================
      // PAGINATION OFFSET
      // ========================================================

      final startLimit =
          previousState?.nextOffset ?? 0;

      if (kDebugMode) {
        debugPrint('====================================');
        debugPrint('RUNNING EXPENSE LIST API');
        debugPrint('START LIMIT: $startLimit');
        debugPrint('LOAD MORE: ${event.loadMore}');
        debugPrint('====================================');
      }

      // ========================================================
      // CALL LIST API
      // ========================================================

      final result = await getRunningExpenseList(
        query: event.query,
        startLimit: startLimit,
      );

      // ========================================================
      // IGNORE OLD API RESPONSES
      // ========================================================

      if (requestId != _requestId || emit.isDone) {
        return;
      }

      if (kDebugMode) {
        debugPrint('API RESULT COUNT: ${result.length}');
      }

      // ========================================================
      // CHECK REPEATED PAGE
      // ========================================================

      // Prevent repeatedly appending the same page when
      // the backend ignores the pagination offset.

      if (event.loadMore &&
          previousState != null &&
          result.isNotEmpty &&
          _lastPage != null &&
          listEquals(_lastPage, result)) {

        if (kDebugMode) {
          debugPrint('REPEATED EXPENSE PAGE DETECTED');
        }

        emit(
          previousState.copyWith(
            hasMore: false,
            isLoadingMore: false,
            paginationError: '',
          ),
        );

        return;
      }

      // ========================================================
      // MERGE EXPENSE RECORDS
      // ========================================================

      final mergedList = <RunningExpenseListEntity>[
        ...?previousState?.expenses,
      ];

      final previousCount = mergedList.length;

      // Store indexes only for valid unique expense IDs.

      final existingIndexes = <String, int>{};

      for (int i = 0; i < mergedList.length; i++) {

        final expenseId =
            mergedList[i].expenseId.trim();

        if (_hasValidExpenseId(expenseId)) {
          existingIndexes[expenseId] = i;
        }
      }

      // ========================================================
      // ADD ALL API RECORDS
      // ========================================================

      for (final item in result) {

        final expenseId = item.expenseId.trim();

        // IMPORTANT FIX:
        // API does not always return fld_expense_category_id.
        // Preserve records when the unique ID is missing.

        if (!_hasValidExpenseId(expenseId)) {

          mergedList.add(item);

          continue;
        }

        // If unique ID is available, prevent duplicates.

        final existingIndex =
            existingIndexes[expenseId];

        if (existingIndex == null) {

          existingIndexes[expenseId] =
              mergedList.length;

          mergedList.add(item);

        } else {

          mergedList[existingIndex] = item;
        }
      }

      // ========================================================
      // CHECK PAGINATION
      // ========================================================

      final receivedNewRecords =
          mergedList.length > previousCount;

      final hasMore =
          result.isNotEmpty && receivedNewRecords;

      final nextOffset =
          startLimit + result.length;

      _lastPage =
          List<RunningExpenseListEntity>.unmodifiable(
        result,
      );

      // ========================================================
      // DEBUG FINAL LIST
      // ========================================================

      if (kDebugMode) {

        debugPrint('====================================');

        debugPrint(
          'API RESULT COUNT: ${result.length}',
        );

        debugPrint(
          'PREVIOUS COUNT: $previousCount',
        );

        debugPrint(
          'FINAL LIST COUNT: ${mergedList.length}',
        );

        debugPrint(
          'NEXT OFFSET: $nextOffset',
        );

        debugPrint(
          'HAS MORE: $hasMore',
        );

        debugPrint('====================================');
      }

      // ========================================================
      // SUCCESS STATE
      // ========================================================

      emit(
        RunningExpenseListSuccess(

          expenses:
              List<RunningExpenseListEntity>.unmodifiable(
            mergedList,
          ),

          query: event.query,

          nextOffset: nextOffset,

          hasMore: hasMore,

          isLoadingMore: false,

          paginationError: '',
        ),
      );

    } catch (e) {

      // Ignore errors from outdated API requests.

      if (requestId != _requestId || emit.isDone) {
        return;
      }

      final message = e.toString().replaceFirst(
        'Exception: ',
        '',
      );

      if (kDebugMode) {
        debugPrint('EXPENSE LIST ERROR: $message');
      }

      // ========================================================
      // PAGINATION ERROR
      // ========================================================

      if (previousState != null) {

        emit(
          previousState.copyWith(

            isLoadingMore: false,

            paginationError: message,
          ),
        );

      } else {

        // ======================================================
        // INITIAL API ERROR
        // ======================================================

        emit(
          RunningExpenseListError(message),
        );
      }

    } finally {

      // ========================================================
      // COMPLETE REFRESH INDICATOR
      // ========================================================

      final completer = event.completer;

      if (completer != null &&
          !completer.isCompleted) {

        completer.complete();
      }
    }
  }

  // ============================================================
  // VALIDATE UNIQUE EXPENSE ID
  // ============================================================

  bool _hasValidExpenseId(String value) {

    final id = value.trim().toLowerCase();

    return id.isNotEmpty &&
        id != '0' &&
        id != 'null';
  }
}