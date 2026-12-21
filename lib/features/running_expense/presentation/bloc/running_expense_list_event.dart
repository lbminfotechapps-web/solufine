import 'dart:async';

import '../../domain/entities/running_expense_query.dart';

abstract class RunningExpenseListEvent {
  const RunningExpenseListEvent();
}

class GetRunningExpenseListEvent
    extends RunningExpenseListEvent {
  final RunningExpenseQuery query;

  final bool loadMore;

  final Completer<void>? completer;

  const GetRunningExpenseListEvent({
    required this.query,
    this.loadMore = false,
    this.completer,
  });
}