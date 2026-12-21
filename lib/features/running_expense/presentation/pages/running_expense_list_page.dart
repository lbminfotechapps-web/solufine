import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/intl.dart';

import 'package:solufine/core/theme/app_colors.dart';
import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';

import '../../domain/entities/expense_category_entity.dart';
import '../../domain/entities/running_expense_list_entity.dart';
import '../../domain/entities/running_expense_query.dart';

import '../../domain/usecases/get_expense_categories.dart';
import '../../domain/usecases/update_running_expense_status.dart';

import '../bloc/running_expense_bloc.dart';
import '../bloc/running_expense_list_bloc.dart';
import '../bloc/running_expense_list_event.dart';
import '../bloc/running_expense_list_state.dart';

import '../widgets/expense_style.dart';
import '../widgets/expense_summary_card.dart';
import '../widgets/running_expense_list_card.dart';

import 'running_expense_page.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

// ============================================================
// RUNNING EXPENSE LIST PAGE
// ============================================================

class RunningExpenseListPage extends StatefulWidget {
  final String userId;
  final int maxBackdatedDays;

  const RunningExpenseListPage({
    super.key,
    required this.userId,
    this.maxBackdatedDays = 0,
  });

  @override
  State<RunningExpenseListPage> createState() =>
      _RunningExpenseListPageState();
}

class _RunningExpenseListPageState
    extends State<RunningExpenseListPage> {


// ============================================================
// CHECK PDF URL
// ============================================================

bool _isPdfUrl(String url) {
  final uri = Uri.tryParse(url.trim());

  if (uri == null) return false;

  return uri.path.toLowerCase().endsWith('.pdf');
}

  // ============================================================
  // VARIABLES
  // ============================================================

  _ExpenseFilters _filters = const _ExpenseFilters();

  bool _isOpeningForm = false;
  bool _isOpeningFilters = false;
  String? _updatingExpenseId;

  // ============================================================
  // THEME COLORS
  // ============================================================

  Color get _primary => context.appPrimary;

  Color get _surface => context.appSurface;

  Color get _textColor => context.appText;

  Color get _secondaryText => context.appSubText;

  Color get _border => context.appBorder;

  // ============================================================
  // INITIALIZATION
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadExpenses();
  }

  // ============================================================
  // CREATE API QUERY
  // ============================================================

  RunningExpenseQuery _createQuery() {
    final range = _filters.dateRange;

    return RunningExpenseQuery(
      userId: widget.userId,

      fromDate: range == null
          ? ''
          : DateFormat('yyyy-MM-dd').format(
              range.start,
            ),

      toDate: range == null
          ? ''
          : DateFormat('yyyy-MM-dd').format(
              range.end,
            ),

      categoryId: _filters.categoryId,

      status: _filters.status,

      searchText: _filters.searchText.trim(),
    );
  }

  // ============================================================
  // LOAD EXPENSE LIST
  // ============================================================

  void _loadExpenses() {
    if (!mounted) return;

    final bloc =
        context.read<RunningExpenseListBloc>();

    if (bloc.isClosed) return;

    bloc.add(
      GetRunningExpenseListEvent(
        query: _createQuery(),
      ),
    );
  }

  // ============================================================
  // PULL TO REFRESH
  // ============================================================

  Future<void> _refreshExpenses() async {
    final bloc =
        context.read<RunningExpenseListBloc>();

    if (bloc.isClosed) return;

    final completer = Completer<void>();

    bloc.add(
      GetRunningExpenseListEvent(
        query: _createQuery(),
        completer: completer,
      ),
    );

    await completer.future;
  }

  // ============================================================
  // PAGINATION
  // ============================================================

  void _loadMore(RunningExpenseListSuccess state) {
    if (state.isLoadingMore || !state.hasMore) {
      return;
    }

    if (state.query != _createQuery()) {
      _loadExpenses();
      return;
    }

    context.read<RunningExpenseListBloc>().add(
      GetRunningExpenseListEvent(
        query: state.query,
        loadMore: true,
      ),
    );
  }

  // ============================================================
  // OPEN FILTER BOTTOM SHEET
  // ============================================================

  Future<void> _openFilters() async {
    if (_isOpeningFilters) return;

    _isOpeningFilters = true;

    try {
      final result =
          await showModalBottomSheet<_ExpenseFilters>(

        context: context,

        isScrollControlled: true,

        useSafeArea: true,

        showDragHandle: true,

        backgroundColor: _surface,

        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(25),
          ),
        ),

        builder: (_) {
          return _ExpenseFilterSheet(
            initialFilters: _filters,
          );
        },
      );

      if (!mounted || result == null) return;

      setState(() {
        _filters = result;
      });

      // CALL API ONLY AFTER APPLY FILTERS

      _loadExpenses();

    } finally {
      _isOpeningFilters = false;
    }
  }

  // ============================================================
  // CLEAR ALL FILTERS
  // ============================================================

  void _resetFilters() {
    setState(() {
      _filters = const _ExpenseFilters();
    });

    _loadExpenses();
  }

  // ============================================================
  // OPEN ADD EXPENSE PAGE
  // ============================================================

  Future<void> _openAddExpense() async {
    if (_isOpeningForm) return;

    if (widget.userId.trim().isEmpty ||
        widget.userId == '0') {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Login user not available',
          ),
        ),
      );

      return;
    }

    _isOpeningForm = true;

    try {
      final result =
          await Navigator.of(context).push<bool>(

        MaterialPageRoute(
          builder: (_) =>
              BlocProvider<RunningExpenseBloc>(

            create: (_) =>
                GetIt.instance<RunningExpenseBloc>(),

            child: RunningExpensePage(
              userId: widget.userId,

              maxBackdatedDays:
                  widget.maxBackdatedDays,
            ),
          ),
        ),
      );

      if (!mounted) return;

      if (result == true) {
        _resetFilters();
      }

    } finally {
      _isOpeningForm = false;
    }
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,

      appBar: CustomAppBar(
        title: 'Running Expense',

       // subtitle: 'Expense history & tracking',

        leading: IconButton(
          onPressed: () =>
              Navigator.maybePop(context),

          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
          ),
        ),
      ),

      body: SafeArea(
        bottom: false,

        child: BlocBuilder<
            RunningExpenseListBloc,
            RunningExpenseListState>(

          builder: (context, state) {

            final expenses =
                state is RunningExpenseListSuccess
                    ? state.expenses
                    : <RunningExpenseListEntity>[];

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 750,
                ),

                child: RefreshIndicator(
                  onRefresh: _refreshExpenses,

                  color: _primary,

                  child: CustomScrollView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),

                    slivers: [

                      // ========================================
                      // SUMMARY + COMPACT FILTER TOOLBAR
                      // ========================================

                      SliverToBoxAdapter(
                        child: Padding(
                          padding:
                              const EdgeInsets.fromLTRB(
                            12, 10, 12, 0,
                          ),

                          child: Column(
                            children: [

                              if (state
                                  is RunningExpenseListSuccess)

                                ExpenseSummaryCard(
                                  expenses: expenses,
                                ),

                              const SizedBox(height: 8),

                              _buildHistoryToolbar(
                                expenses,
                              ),

                              if (_filters.activeCount > 0)
                                _buildActiveFilterBar(),

                              const SizedBox(height: 5),
                            ],
                          ),
                        ),
                      ),

                      // ========================================
                      // LOADING
                      // ========================================

                      if (state is RunningExpenseListLoading ||
                          state is RunningExpenseListInitial)

                        SliverToBoxAdapter(
                          child: Padding(
                            padding:
                                const EdgeInsets.all(40),

                            child: Center(
                              child:
                                  CircularProgressIndicator(
                                color: _primary,
                              ),
                            ),
                          ),
                        )

                      // ========================================
                      // ERROR
                      // ========================================

                      else if (
                          state is RunningExpenseListError)

                        SliverToBoxAdapter(
                          child: _buildErrorState(
                            state.message,
                          ),
                        )

                      // ========================================
                      // EMPTY LIST
                      // ========================================

                      else if (
                          state is RunningExpenseListSuccess &&
                          expenses.isEmpty)

                        SliverToBoxAdapter(
                          child: _buildEmptyState(),
                        )

                      // ========================================
                      // EXPENSE RECORDS
                      // ========================================

                      else if (
                          state is RunningExpenseListSuccess)
                        ...[

                        SliverPadding(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 12,
                          ),

                          sliver: SliverList(
                            delegate:
                                SliverChildBuilderDelegate(

                              (context, index) {

                                final expense =
                                    expenses[index];

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: RunningExpenseListCard(
                                    expense: expense,
                                    onTap: () => _showExpenseDetails(expense),
                                    actions: expense.canReview
                                        ? _buildExpenseActionButtons(expense)
                                        : null,
                                  ),
                                );
                              },

                              childCount: expenses.length,
                            ),
                          ),
                        ),

                        SliverToBoxAdapter(
                          child: _buildPaginationFooter(
                            state,
                          ),
                        ),
                      ],

                      // SPACE FOR FLOATING BUTTON

                      const SliverToBoxAdapter(
                        child: SizedBox(height: 85),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),

      // ========================================================
      // FLOATING ADD EXPENSE BUTTON
      // ========================================================

      floatingActionButton:
          FloatingActionButton.extended(

        onPressed: _openAddExpense,

        backgroundColor: context.appPrimary,

        foregroundColor: context.appOnPrimary,

        elevation: 3,

        extendedPadding:
            const EdgeInsets.symmetric(
          horizontal: 15,
        ),

        icon: const Icon(
          Icons.add_rounded,
          size: 22,
        ),

        label: const Text(
          'Add Expense',

          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
      ),
    );
  }

  // ============================================================
  // COMPACT HISTORY TOOLBAR
  // ============================================================

  Widget _buildHistoryToolbar(
    List<RunningExpenseListEntity> expenses,
  ) {
    final filterCount = _filters.activeCount;

    return Row(
      children: [

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Text(
                'Expense History',

                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _textColor,
                ),
              ),

              // const SizedBox(height: 2),

              // Text(
              //   '${expenses.length} records',

              //   style: TextStyle(
              //     fontSize: 11,
              //     color: _secondaryText,
              //   ),
              // ),
            ],
          ),
        ),

        // CATEGORY BREAKDOWN BUTTON

        if (expenses.isNotEmpty)
          _buildToolbarIcon(
            icon: Icons.bar_chart_rounded,

            tooltip: 'Category Breakdown',

            onTap: () =>
                _showCategoryBreakdown(expenses),
          ),

        const SizedBox(width: 7),

        // FILTER BUTTON

        Material(
          color: filterCount > 0
              ? context.appPrimary
              : _surface,

          borderRadius:
              BorderRadius.circular(12),

          child: InkWell(
            onTap: _openFilters,

            borderRadius:
                BorderRadius.circular(12),

            child: Container(
              constraints: const BoxConstraints(
                minHeight: 43,
              ),

              padding:
                  const EdgeInsets.symmetric(
                horizontal: 11,
                vertical: 8,
              ),

              decoration: BoxDecoration(
                borderRadius:
                    BorderRadius.circular(12),

                border: Border.all(
                  color: filterCount > 0
                      ? context.appPrimary
                      : _border,
                ),
              ),

              child: Row(
                mainAxisSize: MainAxisSize.min,

                children: [
                  Icon(
                    Icons.tune_rounded,

                    size: 18,

                    color: filterCount > 0
                        ? context.appOnPrimary
                        : _primary,
                  ),

                  const SizedBox(width: 6),

                  Text(
                    filterCount == 0
                        ? 'Filter'
                        : 'Filter ($filterCount)',

                    style: TextStyle(
                      fontSize: 12,

                      fontWeight:
                          FontWeight.w700,

                      color: filterCount > 0
                          ? context.appOnPrimary
                          : _textColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // COMMON TOOLBAR ICON
  // ============================================================

  Widget _buildToolbarIcon({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,

      child: Material(
        color: _surface,

        borderRadius:
            BorderRadius.circular(12),

        child: InkWell(
          onTap: onTap,

          borderRadius:
              BorderRadius.circular(12),

          child: Container(
            width: 43,
            height: 43,

            decoration: BoxDecoration(
              borderRadius:
                  BorderRadius.circular(12),

              border: Border.all(
                color: _border,
              ),
            ),

            child: Icon(
              icon,
              size: 21,
              color: _primary,
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // ACTIVE FILTER INFORMATION
  // ============================================================

  Widget _buildActiveFilterBar() {
    final count = _filters.activeCount;

    return Padding(
      padding: const EdgeInsets.only(top: 4),

      child: Row(
        children: [
          Icon(
            Icons.filter_alt_outlined,
            color: _primary,
            size: 15,
          ),

          const SizedBox(width: 5),

          Expanded(
            child: Text(
              '$count active ${count == 1 ? 'filter' : 'filters'}',

              style: TextStyle(
                fontSize: 11,
                color: _primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          TextButton(
            onPressed: _resetFilters,

            style: TextButton.styleFrom(
              foregroundColor: _primary,
              visualDensity: VisualDensity.compact,
            ),

            child: const Text(
              'Clear all',

              style: TextStyle(
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CATEGORY BREAKDOWN BOTTOM SHEET
  // ============================================================

  void _showCategoryBreakdown(
    List<RunningExpenseListEntity> expenses,
  ) {
    final categoryAmounts = <String, double>{};

    for (final item in expenses) {

      final name = ExpenseStyle.titleCase(
        item.categoryName,
      );

      categoryAmounts.update(
        name,

        (value) => value + item.amount,

        ifAbsent: () => item.amount,
      );
    }

    final entries =
        categoryAmounts.entries.toList()
          ..sort(
            (a, b) =>
                b.value.compareTo(a.value),
          );

    final total = expenses.fold<double>(
      0,

      (sum, item) => sum + item.amount,
    );

    showModalBottomSheet<void>(
      context: context,

      isScrollControlled: true,

      useSafeArea: true,

      showDragHandle: true,

      backgroundColor: _surface,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),

      builder: (sheetContext) {
        return SafeArea(
          top: false,

          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  MediaQuery.sizeOf(sheetContext)
                          .height *
                      0.75,
            ),

            child: SingleChildScrollView(
              padding:
                  const EdgeInsets.fromLTRB(
                16, 0, 16, 20,
              ),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Category Breakdown',

                          style: TextStyle(
                            fontSize: 19,
                            color: _textColor,
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                      ),

                      IconButton(
                        onPressed: () =>
                            Navigator.pop(
                          sheetContext,
                        ),

                        icon: const Icon(
                          Icons.close_rounded,
                        ),
                      ),
                    ],
                  ),

                  Text(
                    '${entries.length} categories · '
                    'Loaded records',

                    style: TextStyle(
                      fontSize: 11,
                      color: _secondaryText,
                    ),
                  ),

                  const SizedBox(height: 14),

                  Container(
                    width: double.infinity,

                    padding:
                        const EdgeInsets.all(14),

                    decoration: BoxDecoration(
                      gradient:
                          context.appBackgroundGradient,

                      borderRadius:
                          BorderRadius.circular(15),
                    ),

                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      children: [
                        Text(
                          'TOTAL EXPENSES',

                          style: TextStyle(
                            color: context.appOnPrimary.withValues(alpha: 0.7),
                            fontSize: 10,
                            letterSpacing: 1.2,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          _currency(total),

                          style: TextStyle(
                            fontSize: 25,
                            color: context.appOnPrimary,
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  ...entries.map((entry) {

                    final percentage = total > 0
                        ? (entry.value / total)
                            .clamp(0.0, 1.0)
                            .toDouble()
                        : 0.0;

                    return Padding(
                      padding:
                          const EdgeInsets.only(
                        bottom: 17,
                      ),

                      child: Column(
                        children: [

                          Row(
                            children: [
                              Icon(
                                ExpenseStyle.categoryIcon(
                                  entry.key,
                                ),

                                size: 19,

                                color: _primary,
                              ),

                              const SizedBox(
                                width: 8,
                              ),

                              Expanded(
                                child: Text(
                                  entry.key,

                                  style: TextStyle(
                                    fontSize: 13,
                                    color:
                                        _textColor,
                                    fontWeight:
                                        FontWeight.w600,
                                  ),
                                ),
                              ),

                              Text(
                                _currency(
                                  entry.value,
                                ),

                                style: TextStyle(
                                  fontSize: 12,
                                  color: _textColor,
                                  fontWeight:
                                      FontWeight.w700,
                                ),
                              ),

                              const SizedBox(
                                width: 8,
                              ),

                              Text(
                                '${(percentage * 100).toStringAsFixed(1)}%',

                                style: TextStyle(
                                  fontSize: 10,
                                  color:
                                      _secondaryText,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          ClipRRect(
                            borderRadius:
                                BorderRadius.circular(
                              10,
                            ),

                            child:
                                LinearProgressIndicator(
                              value: percentage,

                              minHeight: 7,

                              backgroundColor:
                                  _primary.withValues(
                                alpha: 0.10,
                              ),

                              valueColor:
                                  AlwaysStoppedAnimation<
                                      Color>(
                                _primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // PAGINATION FOOTER
  // ============================================================

  Widget _buildPaginationFooter(
    RunningExpenseListSuccess state,
  ) {
    if (state.isLoadingMore) {
      return Padding(
        padding: const EdgeInsets.all(16),

        child: Center(
          child: CircularProgressIndicator(
            color: _primary,
          ),
        ),
      );
    }

    if (state.paginationError.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.all(12),

        child: Column(
          children: [
            Text(
              state.paginationError,
              textAlign: TextAlign.center,
            ),

            TextButton.icon(
              onPressed: () =>
                  _loadMore(state),

              icon: const Icon(
                Icons.refresh_rounded,
              ),

              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (!state.hasMore) {
      return Padding(
        padding: const EdgeInsets.all(10),

        child: Center(
          child: Text(
            'All available expenses loaded',

            style: TextStyle(
              fontSize: 11,
              color: _secondaryText,
            ),
          ),
        ),
      );
    }

    return Center(
      child: TextButton.icon(
        onPressed: () => _loadMore(state),

        icon: const Icon(
          Icons.expand_more_rounded,
        ),

        label: const Text('Load more'),

        style: TextButton.styleFrom(
          foregroundColor: _primary,
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(25),

      child: Column(
        children: [

          Container(
            width: 64,
            height: 64,

            decoration: BoxDecoration(
              color: _primary.withValues(
                alpha: 0.10,
              ),

              borderRadius:
                  BorderRadius.circular(20),
            ),

            child: Icon(
              Icons.receipt_long_outlined,
              size: 32,
              color: _primary,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            'No expenses found',

            style: TextStyle(
              fontSize: 16,
              color: _textColor,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            _filters.activeCount > 0
                ? 'Try changing your filters.'
                : 'Add an expense to get started.',

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 12,
              color: _secondaryText,
            ),
          ),

          const SizedBox(height: 10),

          if (_filters.activeCount > 0)
            OutlinedButton(
              onPressed: _resetFilters,

              child: const Text(
                'Clear filters',
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // ERROR STATE
  // ============================================================

  Widget _buildErrorState(String message) {
    return Padding(
      padding: const EdgeInsets.all(25),

      child: Column(
        children: [
          Icon(
            Icons.cloud_off_rounded,

            size: 42,

            color: _secondaryText,
          ),

          const SizedBox(height: 10),

          Text(
            message,

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 13,
              color: _textColor,
            ),
          ),

          const SizedBox(height: 10),

          OutlinedButton.icon(
            onPressed: _loadExpenses,

            icon: const Icon(
              Icons.refresh_rounded,
            ),

            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EXPENSE DETAILS BOTTOM SHEET
  // ============================================================

  // ============================================================
  // APPROVE / REJECT EXPENSE
  // ============================================================

  Future<void> _updateExpenseStatus({
    required RunningExpenseListEntity expense,
    required String expenseStatus,
  }) async {
    if (_updatingExpenseId != null || !expense.canReview) return;
    if (expenseStatus != '1' && expenseStatus != '2') return;

    if (!expense.hasValidExpenseId) {
      _showReviewMessage('Expense record ID is missing', isError: true);
      return;
    }
    if ((int.tryParse(widget.userId.trim()) ?? 0) <= 0) {
      _showReviewMessage('Login user not available', isError: true);
      return;
    }

    final isApprove = expenseStatus == '1';
    final action = isApprove ? 'Approve' : 'Reject';
    final color = isApprove
        ? context.appPrimary
        : context.appError;

    setState(() => _updatingExpenseId = expense.expenseId);

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: Icon(
            isApprove ? Icons.check_circle_outline : Icons.cancel_outlined,
            color: color,
            size: 36,
          ),
          title: Text('$action expense?'),
          content: Text(
            '${ExpenseStyle.titleCase(expense.categoryName)}\n'
            '${expense.expenseBy}\n'
            '${_currency(expense.amount)}\n\n'
            'Confirm to ${action.toLowerCase()} this expense.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: color),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(action),
            ),
          ],
        ),
      );

      if (confirmed != true || !mounted) return;

      final message = await GetIt.instance<UpdateRunningExpenseStatus>()(
        userId: widget.userId.trim(),
        expenseId: expense.expenseId.trim(),
        expenseStatus: expenseStatus,
      );

      if (!mounted) return;
      _showReviewMessage(message);
      await _refreshExpenses();
    } catch (e) {
      if (!mounted) return;
      _showReviewMessage(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _updatingExpenseId = null);
    }
  }

  void _showReviewMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? context.appError
            : context.appPrimary,
        behavior: SnackBarBehavior.floating,
      ));
  }

  // ============================================================
  // REVIEW ACTION BUTTONS
  // ============================================================

  Widget _buildExpenseActionButtons(RunningExpenseListEntity expense) {
    if (!expense.canReview) return const SizedBox.shrink();

    final isUpdating = _updatingExpenseId == expense.expenseId;
    final enabled = _updatingExpenseId == null && expense.hasValidExpenseId;
    final rejectColor = context.appError;

    if (isUpdating) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: _primary),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              'Updating expense...',
              style: TextStyle(fontSize: 12, color: _secondaryText),
            ),
          ),
        ],
      );
    }

    final reject = OutlinedButton.icon(
      onPressed: enabled
          ? () => _updateExpenseStatus(expense: expense, expenseStatus: '2')
          : null,
      icon: const Icon(Icons.close_rounded, size: 19),
      label: const Text('Reject', textAlign: TextAlign.center),
      style: OutlinedButton.styleFrom(
        foregroundColor: rejectColor,
        backgroundColor: rejectColor.withValues(alpha: 0.04),
        side: BorderSide(color: rejectColor.withValues(alpha: 0.30)),
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    final approve = FilledButton.icon(
      onPressed: enabled
          ? () => _updateExpenseStatus(expense: expense, expenseStatus: '1')
          : null,
      icon: const Icon(Icons.check_rounded, size: 19),
      label: const Text('Approve', textAlign: TextAlign.center),
      style: FilledButton.styleFrom(
        backgroundColor: context.appPrimary,
        foregroundColor: context.appOnPrimary,
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(13) / 13;
            if (constraints.maxWidth < 250 * textScale) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [reject, const SizedBox(height: 8), approve],
              );
            }
            return Row(
              children: [
                Expanded(child: reject),
                const SizedBox(width: 10),
                Expanded(child: approve),
              ],
            );
          },
        ),
        if (!expense.hasValidExpenseId)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Expense record ID unavailable',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: rejectColor),
            ),
          ),
      ],
    );
  }


  // void _showExpenseDetails(
  //   RunningExpenseListEntity expense,
  // ) {
  //   showModalBottomSheet<void>(
  //     context: context,

  //     isScrollControlled: true,

  //     useSafeArea: true,

  //     showDragHandle: true,

  //     backgroundColor: _surface,

  //     shape: const RoundedRectangleBorder(
  //       borderRadius: BorderRadius.vertical(
  //         top: Radius.circular(24),
  //       ),
  //     ),

  //     builder: (sheetContext) {

  //       return SafeArea(
  //         top: false,

  //         child: ConstrainedBox(
  //           constraints: BoxConstraints(
  //             maxHeight:
  //                 MediaQuery.sizeOf(sheetContext)
  //                         .height *
  //                     0.85,
  //           ),

  //           child: SingleChildScrollView(
  //             padding:
  //                 const EdgeInsets.fromLTRB(
  //               16, 0, 16, 16,
  //             ),

  //             child: Column(
  //               crossAxisAlignment:
  //                   CrossAxisAlignment.start,

  //               children: [

  //                 Row(
  //                   children: [
  //                     Expanded(
  //                       child: Text(
  //                         'Expense Details',

  //                         style: TextStyle(
  //                           fontSize: 19,
  //                           fontWeight:
  //                               FontWeight.w800,
  //                           color: _textColor,
  //                         ),
  //                       ),
  //                     ),

  //                     IconButton(
  //                       onPressed: () =>
  //                           Navigator.pop(
  //                         sheetContext,
  //                       ),

  //                       icon: const Icon(
  //                         Icons.close_rounded,
  //                       ),
  //                     ),
  //                   ],
  //                 ),

  //                 const SizedBox(height: 8),

  //                 // AMOUNT AND CATEGORY CARD

  //                 Container(
  //                   padding:
  //                       const EdgeInsets.all(12),

  //                   decoration: BoxDecoration(
  //                     color: _primary.withValues(
  //                       alpha: 0.08,
  //                     ),

  //                     borderRadius:
  //                         BorderRadius.circular(14),
  //                   ),

  //                   child: Row(
  //                     children: [

  //                       Icon(
  //                         ExpenseStyle.categoryIcon(
  //                           expense.categoryName,
  //                         ),

  //                         color: _primary,

  //                         size: 30,
  //                       ),

  //                       const SizedBox(width: 10),

  //                       Expanded(
  //                         child: Column(
  //                           crossAxisAlignment:
  //                               CrossAxisAlignment.start,

  //                           children: [
  //                             Text(
  //                               ExpenseStyle.titleCase(
  //                                 expense.categoryName,
  //                               ),

  //                               style: TextStyle(
  //                                 fontSize: 14,
  //                                 color: _textColor,
  //                                 fontWeight:
  //                                     FontWeight.w700,
  //                               ),
  //                             ),

  //                             const SizedBox(
  //                               height: 3,
  //                             ),

  //                             Text(
  //                               expense.expenseBy,

  //                               style: TextStyle(
  //                                 fontSize: 11,
  //                                 color:
  //                                     _secondaryText,
  //                               ),
  //                             ),
  //                           ],
  //                         ),
  //                       ),

  //                       Flexible(
  //                         child: Text(
  //                           _currency(expense.amount),

  //                           textAlign: TextAlign.end,

  //                           style: TextStyle(
  //                             fontSize: 20,
  //                             color: _primary,
  //                             fontWeight:
  //                                 FontWeight.w800,
  //                           ),
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                 ),

  //                 const SizedBox(height: 12),

  //                 if (expense.expenseId.isNotEmpty)
  //                   _detailRow(
  //                     'Expense ID',
  //                     expense.expenseId,
  //                   ),

  //                 _detailRow(
  //                   'Expense date',
  //                   _dateKey(expense),
  //                 ),

  //                 _detailRow(
  //                   'Category',
  //                   ExpenseStyle.titleCase(
  //                     expense.categoryName,
  //                   ),
  //                 ),

  //                 if (expense.employeeId.isNotEmpty)
  //                   _detailRow(
  //                     'Employee ID',
  //                     expense.employeeId,
  //                   ),

  //                 _detailRow(
  //                   'Expense by',
  //                   expense.expenseBy,
  //                 ),

  //                 _detailRow(
  //                   'Status',
  //                   expense.statusName,
  //                 ),

  //                 _detailRow(
  //                   'Updated by',
  //                   expense.updatedByName.isEmpty
  //                       ? 'Not updated'
  //                       : expense.updatedByName,
  //                 ),

  //                 if (expense.remark.isNotEmpty)
  //                   _detailRow(
  //                     'Remark',
  //                     expense.remark,
  //                   ),

  //                 if (expense.geoAddress.isNotEmpty)
  //                   _detailRow('Location', expense.geoAddress),

  //                 const Divider(height: 24),

  //                 Text(
  //                   'Supporting documents',

  //                   style: TextStyle(
  //                     fontSize: 14,
  //                     color: _textColor,
  //                     fontWeight: FontWeight.w700,
  //                   ),
  //                 ),

  //                 const SizedBox(height: 10),

  //                 Row(
  //                   children: [

  //                     Expanded(
  //                       child: _attachmentPreview(
  //                         title: 'Selfie',

  //                         imageUrl:
  //                             expense.selfieUrl,

  //                         icon: Icons.face_rounded,
  //                       ),
  //                     ),

  //                     const SizedBox(width: 10),

  //                     Expanded(
  //                       child: _attachmentPreview(
  //                         title: 'Bill attachment',

  //                         imageUrl:
  //                             expense.billUrl,

  //                         icon: Icons.receipt_long,
  //                       ),
  //                     ),
  //                   ],
  //                 ),

  //                 const SizedBox(height: 18),

  //                 SizedBox(
  //                   width: double.infinity,

  //                   height: 46,

  //                   child: ElevatedButton(
  //                     onPressed: () =>
  //                         Navigator.pop(
  //                       sheetContext,
  //                     ),

  //                     style: ElevatedButton.styleFrom(
  //                       elevation: 0,

  //                       backgroundColor:
  //                           context.appPrimary,

  //                       foregroundColor:
  //                           context.appOnPrimary,

  //                       shape:
  //                           RoundedRectangleBorder(
  //                         borderRadius:
  //                             BorderRadius.circular(
  //                           12,
  //                         ),
  //                       ),
  //                     ),

  //                     child: const Text(
  //                       'Close',
  //                     ),
  //                   ),
  //                 ),
  //               ],
  //             ),
  //           ),
  //         ),
  //       );
  //     },
  //   );
  // }

  void _showExpenseDetails(
  RunningExpenseListEntity expense,
) {
  final statusColor = _expenseStatusColor(
    expense.statusName,
  );

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: _surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(28),
      ),
    ),

    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight:
                MediaQuery.sizeOf(sheetContext).height *
                    0.85,
          ),

          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              // HEADER
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  16, 0, 12, 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Expense Details',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: _textColor,
                        ),
                      ),
                    ),

                    InkWell(
                      borderRadius:
                          BorderRadius.circular(30),
                      onTap: () =>
                          Navigator.pop(sheetContext),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: _secondaryText.withValues(
                            alpha: 0.08,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: _secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // SCROLLABLE CONTENT
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                  ),

                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [

                      // EXPENSE SUMMARY CARD
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),

                        decoration: BoxDecoration(
                          color: _primary.withValues(
                            alpha: 0.06,
                          ),
                          borderRadius:
                              BorderRadius.circular(16),
                          border: Border.all(
                            color: _primary.withValues(
                              alpha: 0.12,
                            ),
                          ),
                        ),

                        child: Column(
                          children: [
                            Row(
                              children: [

                                // CATEGORY ICON
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: _primary.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius:
                                        BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    ExpenseStyle.categoryIcon(
                                      expense.categoryName,
                                    ),
                                    color: _primary,
                                    size: 25,
                                  ),
                                ),

                                const SizedBox(width: 10),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,

                                    children: [
                                      Text(
                                        ExpenseStyle.titleCase(
                                          expense.categoryName,
                                        ),
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight:
                                              FontWeight.w700,
                                          color: _textColor,
                                        ),
                                      ),

                                      const SizedBox(height: 3),

                                      Text(
                                        expense.expenseBy,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: _secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // STATUS BADGE
                                Container(
                                  padding:
                                      const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius:
                                        BorderRadius.circular(20),
                                  ),

                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: statusColor,
                                          shape: BoxShape.circle,
                                        ),
                                      ),

                                      const SizedBox(width: 5),

                                      Text(
                                        expense.statusName,
                                        style: TextStyle(
                                          color: statusColor,
                                          fontSize: 11,
                                          fontWeight:
                                              FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                              child: Divider(
                                height: 1,
                                color: _primary.withValues(
                                  alpha: 0.12,
                                ),
                              ),
                            ),

                            // TOTAL AMOUNT
                            Row(
                              children: [
                                Text(
                                  'Total amount',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _secondaryText,
                                  ),
                                ),

                                const SizedBox(width: 10),

                                Expanded(
                                  child: Text(
                                    _currency(expense.amount),
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                      fontSize: 26,
                                      color: _primary,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // EXPENSE INFORMATION CARD
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(16),
                          border: Border.all(
                            color: _secondaryText.withValues(
                              alpha: 0.15,
                            ),
                          ),
                        ),

                        child: Column(
                          children: [

                            // DATE AND EMPLOYEE
                            Row(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _compactExpenseInfo(
                                    icon: Icons.calendar_today_outlined,
                                    label: 'Expense date',
                                    value: _dateKey(expense),
                                  ),
                                ),

                                const SizedBox(width: 12),

                                Expanded(
                                  child: _compactExpenseInfo(
                                    icon: Icons.person_outline_rounded,
                                    label: 'Expense by',
                                    value: expense.expenseBy,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            if (expense.employeeId.isNotEmpty) ...[
                              _compactExpenseInfo(
                                icon: Icons.badge_outlined,
                                label: 'Employee ID',
                                value: expense.employeeId,
                              ),
                              const SizedBox(height: 14),
                            ],

                            // // REPORTING BY
                            // _compactExpenseInfo(
                            //   icon: Icons.manage_accounts_outlined,
                            //   label: 'Reporting Status',
                            //   value: expense.updatedByName.isEmpty
                            //       ? 'Not updated'
                            //       : expense.updatedByName,
                            // ),

                            // // ADMIN BY
                            // _compactExpenseInfo(
                            //   icon: Icons.manage_accounts_outlined,
                            //   label: 'Admin Status',
                            //   value: expense.updatedByName.isEmpty
                            //       ? 'Not updated'
                            //       : expense.updatedByName,
                            // ),

                            // REPORTING STATUS AND ADMIN STATUS
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _compactExpenseInfo(
                                      icon: Icons.manage_accounts_outlined,
                                      label: 'Reporting Status',
                                      value: expense.reportingStatusName.isEmpty
                                          ? 'Not updated'
                                          : expense.reportingStatusName,
                                    ),
                                  ),

                                  const SizedBox(width: 12),

                                  Expanded(
                                    child: _compactExpenseInfo(
                                      icon: Icons.admin_panel_settings_outlined,
                                      label: 'Admin Status',
                                      value: expense.adminStatusName.isEmpty
                                          ? 'Not updated'
                                          : expense.adminStatusName,
                                    ),
                                  ),
                                ],
                              ),

                            // REMARK
                            if (expense.remark.trim().isNotEmpty) ...[
                              Divider(
                                height: 20,
                                color:
                                    _secondaryText.withValues(
                                  alpha: 0.15,
                                ),
                              ),

                              _compactExpenseInfo(
                                icon: Icons.chat_bubble_outline_rounded,
                                label: 'Remark',
                                value: expense.remark,
                              ),
                            ],

                            // LOCATION
                            if (expense.geoAddress.trim().isNotEmpty) ...[
                              const SizedBox(height: 12),

                              _compactExpenseInfo(
                                icon: Icons.location_on_outlined,
                                label: 'Location',
                                value: expense.geoAddress,
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // ATTACHMENT HEADER
                      Row(
                        children: [
                          Icon(
                            Icons.attach_file_rounded,
                            size: 17,
                            color: _secondaryText,
                          ),

                          const SizedBox(width: 5),

                          Expanded(
                            child: Text(
                              'Supporting documents',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _textColor,
                              ),
                            ),
                          ),

                          Text(
                            '${[
                              expense.selfieUrl,
                              expense.billUrl,
                            ].where((url) => url.trim().isNotEmpty).length} files',
                            style: TextStyle(
                              fontSize: 11,
                              color: _secondaryText,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // SUPPORTING DOCUMENTS
                      Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _attachmentPreview(
                              title: 'Selfie',
                              imageUrl: expense.selfieUrl,
                              icon: Icons.face_rounded,
                            ),
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: _attachmentPreview(
                              title: 'Bill attachment',
                              imageUrl: expense.billUrl,
                              icon: Icons.receipt_long_rounded,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              // FIXED BOTTOM BUTTON
              Container(
                padding: const EdgeInsets.fromLTRB(
                  14, 10, 14, 12,
                ),
                decoration: BoxDecoration(
                  color: _surface,
                  border: Border(
                    top: BorderSide(
                      color: _secondaryText.withValues(
                        alpha: 0.10,
                      ),
                    ),
                  ),
                ),

                child: SizedBox(
                  width: double.infinity,
                  height: 44,

                  child: ElevatedButton(
                    onPressed: () =>
                        Navigator.pop(sheetContext),

                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: context.appPrimary,
                      foregroundColor: context.appOnPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                    ),

                    child: const Text(
                      'Close',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Color _expenseStatusColor(String status) {
  switch (status.trim().toLowerCase()) {
    case 'approved':
      return const Color(0xFF16A34A);

    case 'pending':
      return const Color(0xFFD97706);

    case 'rejected':
      return const Color(0xFFDC2626);

    case 'submitted':
      return const Color(0xFF2563EB);

    case 'cancelled':
      return const Color(0xFF64748B);

    default:
      return _secondaryText;
  }
}

Widget _compactExpenseInfo({
  required IconData icon,
  required String label,
  required String value,
}) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        icon,
        size: 17,
        color: _secondaryText,
      ),

      const SizedBox(width: 7),

      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: _secondaryText,
              ),
            ),

            const SizedBox(height: 3),

            Text(
              value.trim().isEmpty ? '-' : value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _textColor,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}


  // ============================================================
  // DETAIL ROW
  // ============================================================

  Widget _detailRow(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 6,
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Expanded(
            flex: 2,

            child: Text(
              label,

              style: TextStyle(
                fontSize: 12,
                color: _secondaryText,
              ),
            ),
          ),

          const SizedBox(width: 8),

          Expanded(
            flex: 3,

            child: Text(
              value.trim().isEmpty
                  ? '-'
                  : value,

              textAlign: TextAlign.end,

              style: TextStyle(
                fontSize: 12,
                color: _textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ATTACHMENT IMAGE PREVIEW
  // ============================================================

  // Widget _attachmentPreview({
  //   required String title,
  //   required String imageUrl,
  //   required IconData icon,
  // }) {

  //   final uri = Uri.tryParse(
  //     imageUrl.trim(),
  //   );

  //   final hasImage =
  //       uri != null &&
  //       uri.host.isNotEmpty &&
  //       (uri.scheme == 'http' ||
  //           uri.scheme == 'https');

  //   return Material(
  //     color: context.appBackground,

  //     borderRadius: BorderRadius.circular(12),

  //     clipBehavior: Clip.antiAlias,

  //     child: InkWell(
  //       onTap: hasImage
  //           ? () => _showFullImage(
  //                 title,
  //                 imageUrl,
  //               )
  //           : null,

  //       child: Column(
  //         children: [

  //           SizedBox(
  //             height: 120,

  //             width: double.infinity,

  //             child: hasImage
  //                 ? Image.network(
  //                     imageUrl,

  //                     fit: BoxFit.cover,

  //                     loadingBuilder:
  //                         (context, child, progress) {

  //                       if (progress == null) {
  //                         return child;
  //                       }

  //                       return Center(
  //                         child:
  //                             CircularProgressIndicator(
  //                           color: _primary,
  //                           strokeWidth: 2,
  //                         ),
  //                       );
  //                     },

  //                     errorBuilder:
  //                         (_, __, ___) =>
  //                             _imagePlaceholder(
  //                       Icons.broken_image_outlined,

  //                       'Image unavailable',
  //                     ),
  //                   )

  //                 : _imagePlaceholder(
  //                     icon,

  //                     'No attachment',
  //                   ),
  //           ),

  //           Padding(
  //             padding: const EdgeInsets.all(9),

  //             child: Row(
  //               children: [
  //                 Icon(
  //                   icon,
  //                   color: _primary,
  //                   size: 16,
  //                 ),

  //                 const SizedBox(width: 5),

  //                 Expanded(
  //                   child: Text(
  //                     title,

  //                     style: TextStyle(
  //                       fontSize: 11,
  //                       color: _textColor,
  //                       fontWeight:
  //                           FontWeight.w600,
  //                     ),
  //                   ),
  //                 ),

  //                 if (hasImage)
  //                   Icon(
  //                     Icons.open_in_full_rounded,
  //                     size: 13,
  //                     color: _secondaryText,
  //                   ),
  //               ],
  //             ),
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }


  // ============================================================
// ATTACHMENT PREVIEW - IMAGE OR PDF
// ============================================================

Widget _attachmentPreview({
  required String title,
  required String imageUrl,
  required IconData icon,
}) {
  final url = imageUrl.trim();

  final uri = Uri.tryParse(url);

  final hasAttachment =
      uri != null &&
      uri.host.isNotEmpty &&
      (uri.scheme == 'http' ||
          uri.scheme == 'https');

  final isPdf = hasAttachment && _isPdfUrl(url);

  const pdfColor = AppColors.error;

  final attachmentColor = isPdf
      ? pdfColor
      : _primary;

  return Material(
    color: context.appBackground,

    borderRadius: BorderRadius.circular(12),

    clipBehavior: Clip.antiAlias,

    child: InkWell(

      // ========================================================
      // OPEN IMAGE OR PDF
      // ========================================================

      onTap: !hasAttachment
          ? null
          : () {
              if (isPdf) {
                _showFullPdf(
                  title,
                  url,
                );
              } else {
                _showFullImage(
                  title,
                  url,
                );
              }
            },

      child: Column(
        children: [

          // ====================================================
          // ATTACHMENT PREVIEW
          // ====================================================

          SizedBox(
            height: 120,

            width: double.infinity,

            child: !hasAttachment

                // NO ATTACHMENT

                ? _imagePlaceholder(
                    icon,
                    'No attachment',
                  )

                : isPdf

                    // PDF PREVIEW

                    ? _buildPdfPreview(url)

                    // IMAGE PREVIEW

                    : Image.network(
                        url,

                        fit: BoxFit.cover,

                        loadingBuilder:
                            (context, child, progress) {

                          if (progress == null) {
                            return child;
                          }

                          return Center(
                            child:
                                CircularProgressIndicator(
                              color: _primary,
                              strokeWidth: 2,
                            ),
                          );
                        },

                        errorBuilder: (_, __, ___) {
                          return _imagePlaceholder(
                            Icons.broken_image_outlined,
                            'Image unavailable',
                          );
                        },
                      ),
          ),

          // ====================================================
          // ATTACHMENT TITLE
          // ====================================================

          Padding(
            padding: const EdgeInsets.all(9),

            child: Row(
              children: [
                Icon(
                  isPdf
                      ? Icons.picture_as_pdf_rounded
                      : icon,

                  color: attachmentColor,

                  size: 17,
                ),

                const SizedBox(width: 5),

                Expanded(
                  child: Text(
                    title,

                    maxLines: 2,

                    overflow: TextOverflow.ellipsis,

                    style: TextStyle(
                      fontSize: 11,

                      color: _textColor,

                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                if (hasAttachment)
                  Icon(
                    Icons.open_in_full_rounded,

                    size: 13,

                    color: _secondaryText,
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}



// ============================================================
// FULL SCREEN PDF VIEWER
// ============================================================

// ============================================================
// FULL SCREEN PDF VIEWER
// ============================================================

void _showFullPdf(
  String title,
  String pdfUrl,
) {
  final uri = Uri.tryParse(pdfUrl.trim());

  // VALIDATE PDF URL

  if (uri == null ||
      uri.host.isEmpty ||
      (uri.scheme != 'http' &&
          uri.scheme != 'https')) {

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Invalid PDF URL'),
      ),
    );

    return;
  }

  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (pdfContext) {

        return Scaffold(
          backgroundColor: pdfContext.appSurface,

          // ==================================================
          // APP BAR
          // ==================================================

          appBar: AppBar(
            backgroundColor: context.appPrimary,

            foregroundColor: context.appOnPrimary,

            elevation: 0,

            leading: IconButton(
              onPressed: () {
                Navigator.pop(pdfContext);
              },

              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 19,
              ),
            ),

            title: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  title,

                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                Text(
                  'PDF Document',

                  style: TextStyle(
                    fontSize: 11,
                    color: context.appOnPrimary.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),

            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 15),

                child: Icon(
                  Icons.picture_as_pdf_rounded,
                  size: 24,
                ),
              ),
            ],
          ),

          // ==================================================
          // PDF VIEWER
          // ==================================================

          body: SafeArea(
            child: SfPdfViewer.network(

              uri.toString(),

              enableDoubleTapZooming: true,

              enableTextSelection: true,

              canShowScrollHead: true,

              canShowScrollStatus: true,

              canShowPaginationDialog: true,

              maxZoomLevel: 5,

              // PDF LOADED SUCCESSFULLY

              onDocumentLoaded: (details) {

                debugPrint(
                  'PDF loaded successfully',
                );

                debugPrint(
                  'Total pages: '
                  '${details.document.pages.count}',
                );
              },

              // PDF LOADING FAILED

              onDocumentLoadFailed: (details) {

                debugPrint(
                  'PDF ERROR: ${details.error}',
                );

                debugPrint(
                  'PDF DESCRIPTION: '
                  '${details.description}',
                );

                if (!pdfContext.mounted) return;

                ScaffoldMessenger.of(pdfContext)
                    .showSnackBar(
                  SnackBar(
                    backgroundColor: context.appError,

                    content: Text(
                      'Unable to open PDF: '
                      '${details.description}',
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    ),
  );
}

// ============================================================
// PDF ATTACHMENT PREVIEW
// ============================================================

Widget _buildPdfPreview(String pdfUrl) {
  const pdfColor = AppColors.error;

  final uri = Uri.tryParse(pdfUrl);

  final fileName =
      uri != null && uri.pathSegments.isNotEmpty
          ? uri.pathSegments.last
          : 'Bill.pdf';

  return Container(
    width: double.infinity,

    padding: const EdgeInsets.all(8),

    decoration: BoxDecoration(
      color: pdfColor.withValues(
        alpha: 0.07,
      ),
    ),

    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,

      children: [
        // PDF ICON

        Container(
          width: 45,
          height: 45,

          decoration: BoxDecoration(
            color: pdfColor.withValues(
              alpha: 0.10,
            ),

            borderRadius: BorderRadius.circular(11),
          ),

          child: const Icon(
            Icons.picture_as_pdf_rounded,

            color: pdfColor,

            size: 29,
          ),
        ),

        const SizedBox(height: 6),

        // PDF TITLE

        const Text(
          'PDF Document',

          style: TextStyle(
            fontSize: 11,

            fontWeight: FontWeight.w700,

            color: pdfColor,
          ),
        ),

        const SizedBox(height: 3),

        // PDF FILE NAME

        Tooltip(
          message: fileName,

          child: Text(
            fileName,

            maxLines: 1,

            overflow: TextOverflow.ellipsis,

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 9,

              color: _secondaryText,
            ),
          ),
        ),

        const SizedBox(height: 5),

        // VIEW PDF TEXT

        Text(
          'Tap to view PDF',

          style: TextStyle(
            fontSize: 10,

            fontWeight: FontWeight.w600,

            color: _primary,
          ),
        ),
      ],
    ),
  );
}


  // ============================================================
  // IMAGE PLACEHOLDER
  // ============================================================

  Widget _imagePlaceholder(
    IconData icon,
    String message,
  ) {
    return Column(
      mainAxisAlignment:
          MainAxisAlignment.center,

      children: [
        Icon(
          icon,
          size: 32,
          color: _secondaryText,
        ),

        const SizedBox(height: 6),

        Text(
          message,

          textAlign: TextAlign.center,

          style: TextStyle(
            fontSize: 11,
            color: _secondaryText,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // FULL SCREEN IMAGE PREVIEW
  // ============================================================

  void _showFullImage(
    String title,
    String imageUrl,
  ) {
    showDialog<void>(
      context: context,

      builder: (dialogContext) {

        return Dialog.fullscreen(
          backgroundColor: AppColors.black,

          child: SafeArea(
            child: Column(
              children: [

                Row(
                  children: [
                    IconButton(
                      onPressed: () =>
                          Navigator.pop(
                        dialogContext,
                      ),

                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.white,
                      ),
                    ),

                    Expanded(
                      child: Text(
                        title,

                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 16,
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),

                Expanded(
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,

                    child: Center(
                      child: Image.network(
                        imageUrl,

                        fit: BoxFit.contain,

                        loadingBuilder:
                            (context, child, progress) {

                          if (progress == null) {
                            return child;
                          }

                          return const Center(
                            child:
                                CircularProgressIndicator(
                              color: AppColors.white,
                            ),
                          );
                        },

                        errorBuilder:
                            (_, __, ___) =>
                                const Center(
                          child: Text(
                            'Unable to load image',

                            style: TextStyle(
                              color: AppColors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // COMMON FORMATTERS
  // ============================================================

  String _dateKey(
    RunningExpenseListEntity expense,
  ) {
    final date = expense.expenseDateTime;

    return date == null
        ? 'Date unavailable'
        : DateFormat('dd MMM yyyy').format(date);
  }

  String _currency(double amount) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    ).format(amount);
  }
}

// ============================================================
// FILTER DATA CLASS
// ============================================================

class _ExpenseFilters {

  final String categoryId;

  final String status;

  final String searchText;

  final String period;

  final DateTimeRange? dateRange;

  const _ExpenseFilters({
    this.categoryId = '',
    this.status = '',
    this.searchText = '',
    this.period = 'All dates',
    this.dateRange,
  });

  // NUMBER OF ACTIVE FILTERS

  int get activeCount {
    return (categoryId.isNotEmpty ? 1 : 0) +
        (status.isNotEmpty ? 1 : 0) +
        (searchText.trim().isNotEmpty ? 1 : 0) +
        (dateRange != null ? 1 : 0);
  }
}

// ============================================================
// EXPENSE FILTER BOTTOM SHEET
// ============================================================

class _ExpenseFilterSheet extends StatefulWidget {

  final _ExpenseFilters initialFilters;

  const _ExpenseFilterSheet({
    required this.initialFilters,
  });

  @override
  State<_ExpenseFilterSheet> createState() =>
      _ExpenseFilterSheetState();
}

class _ExpenseFilterSheetState
    extends State<_ExpenseFilterSheet> {

  // ============================================================
  // FILTER VARIABLES
  // ============================================================

  late String _selectedCategoryId;

  late String _selectedStatus;

  late String _selectedPeriod;

  DateTimeRange? _selectedDateRange;

  late TextEditingController _searchController;

  late Future<List<ExpenseCategoryEntity>>
      _categoriesFuture;

  // CONFIRM APPROVED STATUS CODE WITH BACKEND

  static const Map<String, String> _statuses = {
    '': 'All',
    '0': 'Pending',
    '1': 'Approved',
    '2': 'Rejected',
  };

  static const List<String> _periods = [
    'All dates',
    'Today',
    'Yesterday',
    'Last 7 days',
    'This month',
    'Last month',
    'Custom range',
  ];

  // ============================================================
  // COLORS
  // ============================================================

  Color get _primary => context.appPrimary;

  Color get _surface => context.appSurface;

  Color get _textColor => context.appText;

  Color get _secondaryText =>
      context.appSubText;

  Color get _border => context.appBorder;

  // ============================================================
  // INITIALIZATION
  // ============================================================

  @override
  void initState() {
    super.initState();

    final filters = widget.initialFilters;

    _selectedCategoryId =
        filters.categoryId;

    _selectedStatus =
        filters.status;

    _selectedPeriod =
        filters.period;

    _selectedDateRange =
        filters.dateRange;

    _searchController = TextEditingController(
      text: filters.searchText,
    );

    // FETCH CATEGORY API ONLY WHEN FILTER OPENS

    _categoriesFuture = _getCategories();
  }

  @override
  void dispose() {
    _searchController.dispose();

    super.dispose();
  }

  // ============================================================
  // GET CATEGORY API
  // ============================================================

  Future<List<ExpenseCategoryEntity>>
      _getCategories() async {

    final useCase =
        GetIt.instance<GetExpenseCategories>();

    return await useCase();
  }

  void _retryCategories() {
    setState(() {
      _categoriesFuture = _getCategories();
    });
  }

  // ============================================================
  // RESET FILTER VALUES
  // ============================================================

  void _reset() {
    setState(() {
      _selectedCategoryId = '';

      _selectedStatus = '';

      _selectedPeriod = 'All dates';

      _selectedDateRange = null;

      _searchController.clear();
    });
  }

  // ============================================================
  // APPLY FILTERS
  // ============================================================

  void _applyFilters() {

    FocusScope.of(context).unfocus();

    Navigator.of(context).pop(
      _ExpenseFilters(

        categoryId: _selectedCategoryId,

        status: _selectedStatus,

        period: _selectedPeriod,

        dateRange: _selectedDateRange,

        searchText:
            _searchController.text.trim(),
      ),
    );
  }

  // ============================================================
  // DATE FILTER SELECTION
  // ============================================================

  Future<void> _selectDatePeriod(
    String? period,
  ) async {

    if (period == null) return;

    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    DateTimeRange? range;

    switch (period) {

      case 'All dates':
        range = null;
        break;

      case 'Today':
        range = DateTimeRange(
          start: today,
          end: today,
        );
        break;

      case 'Yesterday':

        final yesterday = DateTime(
          today.year,
          today.month,
          today.day - 1,
        );

        range = DateTimeRange(
          start: yesterday,
          end: yesterday,
        );

        break;

      case 'Last 7 days':

        range = DateTimeRange(
          start: DateTime(
            today.year,
            today.month,
            today.day - 6,
          ),

          end: today,
        );

        break;

      case 'This month':

        range = DateTimeRange(
          start: DateTime(
            today.year,
            today.month,
            1,
          ),

          end: today,
        );

        break;

      case 'Last month':

        range = DateTimeRange(
          start: DateTime(
            today.year,
            today.month - 1,
            1,
          ),

          end: DateTime(
            today.year,
            today.month,
            0,
          ),
        );

        break;

      case 'Custom range':

        final selected =
            await showDateRangePicker(
          context: context,

          firstDate: DateTime(2000),

          lastDate: today,

          initialDateRange:
              _selectedDateRange,

          builder: (context, child) {

            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme:
                    Theme.of(context)
                        .colorScheme
                        .copyWith(
                  primary: _primary,
                ),
              ),

              child: child!,
            );
          },
        );

        if (selected == null || !mounted) {
          return;
        }

        range = selected;

        break;

      default:
        return;
    }

    if (!mounted) return;

    setState(() {
      _selectedPeriod = period;

      _selectedDateRange = range;
    });
  }

  // ============================================================
  // FILTER SHEET BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {

    return SafeArea(
      top: false,

      child: Padding(
        padding: EdgeInsets.only(
          bottom:
              MediaQuery.viewInsetsOf(context).bottom,
        ),

        child: SingleChildScrollView(
          keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior
                  .onDrag,

          padding:
              const EdgeInsets.fromLTRB(
            16, 0, 16, 16,
          ),

          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 600,
              ),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                mainAxisSize: MainAxisSize.min,

                children: [

                  // ============================================
                  // HEADER
                  // ============================================

                  Row(
                    children: [

                      Container(
                        width: 41,
                        height: 41,

                        decoration: BoxDecoration(
                          color: _primary.withValues(
                            alpha: 0.10,
                          ),

                          borderRadius:
                              BorderRadius.circular(
                            12,
                          ),
                        ),

                        child: Icon(
                          Icons.tune_rounded,

                          color: _primary,

                          size: 23,
                        ),
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,

                          children: [
                            Text(
                              'Filter expenses',

                              style: TextStyle(
                                fontSize: 19,

                                fontWeight:
                                    FontWeight.w800,

                                color: _textColor,
                              ),
                            ),

                            const SizedBox(height: 3),

                            Text(
                              'Find the expenses you need',

                              style: TextStyle(
                                fontSize: 11,

                                color: _secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),

                      IconButton(
                        onPressed: () =>
                            Navigator.pop(context),

                        icon: const Icon(
                          Icons.close_rounded,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // ============================================
                  // CATEGORY FILTER
                  // ============================================

                  _label('Expense category'),

                  const SizedBox(height: 7),

                  _buildCategoryDropdown(),

                  const SizedBox(height: 14),

                  // // ============================================
                  // // DATE FILTER
                  // // ============================================

                  // _label('Date range'),

                  // const SizedBox(height: 7),

                  // _buildDateDropdown(),

                  // if (_selectedDateRange != null)
                  //   _buildSelectedDateRange(),

                  // const SizedBox(height: 15),

                  // ============================================
                  // STATUS FILTER
                  // ============================================

                  _label('Approval status'),

                  const SizedBox(height: 7),

                  _buildStatusChips(),

                  const SizedBox(height: 14),

                  // ============================================
                  // SEARCH FILTER
                  // ============================================

                  _label('Search expenses'),

                  const SizedBox(height: 7),

                  _buildSearchField(),

                  const SizedBox(height: 20),

                  Divider(
                    height: 1,
                    color: _border,
                  ),

                  const SizedBox(height: 13),

                  // ============================================
                  // RESET AND APPLY BUTTONS
                  // ============================================

                  Row(
                    children: [

                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _reset,

                          icon: const Icon(
                            Icons.restart_alt_rounded,

                            size: 18,
                          ),

                          label: const Text(
                            'Reset',
                          ),

                          style:
                              OutlinedButton.styleFrom(
                            minimumSize:
                                const Size.fromHeight(
                              47,
                            ),

                            foregroundColor:
                                _primary,

                            side: BorderSide(
                              color: _border,
                            ),

                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(
                                12,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        flex: 2,

                        child: ElevatedButton.icon(
                          onPressed: _applyFilters,

                          icon: const Icon(
                            Icons.check_rounded,

                            size: 20,
                          ),

                          label: const Text(
                            'Apply Filters',

                            style: TextStyle(
                              fontWeight:
                                  FontWeight.w700,
                            ),
                          ),

                          style:
                              ElevatedButton.styleFrom(
                            elevation: 0,

                            minimumSize:
                                const Size.fromHeight(
                              47,
                            ),

                            backgroundColor:
                                context.appPrimary,

                            foregroundColor:
                                context.appOnPrimary,

                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(
                                12,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // CATEGORY DROPDOWN
  // ============================================================

  Widget _buildCategoryDropdown() {

    return FutureBuilder<
        List<ExpenseCategoryEntity>>(

      future: _categoriesFuture,

      builder: (context, snapshot) {

        if (snapshot.connectionState ==
            ConnectionState.waiting) {

          return _filterBox(
            child: Row(
              children: [
                SizedBox(
                  width: 17,

                  height: 17,

                  child:
                      CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _primary,
                  ),
                ),

                const SizedBox(width: 10),

                const Expanded(
                  child: Text(
                    'Loading categories...',
                    style: TextStyle(
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        if (snapshot.hasError) {

          return _filterBox(
            child: InkWell(
              onTap: _retryCategories,

              child: Row(
                children: [
                  Icon(
                    Icons.refresh_rounded,

                    color: _primary,

                    size: 20,
                  ),

                  const SizedBox(width: 10),

                  const Expanded(
                    child: Text(
                      'Unable to load categories. Tap to retry.',

                      style: TextStyle(
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final categories =
            snapshot.data ??
                <ExpenseCategoryEntity>[];

        // PREVENT DUPLICATE DROPDOWN VALUES

        final categoryMap =
            <String, String>{
          '': 'All Categories',
        };

        for (final category in categories) {
          if (category.expenseId.isNotEmpty) {

            categoryMap[category.expenseId] =
                ExpenseStyle.titleCase(
              category.expenseName,
            );
          }
        }

        // RETAIN PREVIOUS SELECTION IF CATEGORY MASTER
        // HAS CHANGED

        if (_selectedCategoryId.isNotEmpty &&
            !categoryMap.containsKey(
              _selectedCategoryId,
            )) {

          categoryMap[_selectedCategoryId] =
              'Selected category '
              '($_selectedCategoryId)';
        }

        return _filterBox(
          child: Row(
            children: [

              Icon(
                Icons.grid_view_rounded,

                color: _primary,

                size: 20,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(

                    value: _selectedCategoryId,

                    isExpanded: true,

                    isDense: true,

                    dropdownColor: _surface,

                    borderRadius:
                        BorderRadius.circular(14),

                    icon: Icon(
                      Icons.keyboard_arrow_down_rounded,

                      color: _secondaryText,
                    ),

                    style: TextStyle(
                      fontSize: 13,

                      color: _textColor,

                      fontWeight: FontWeight.w600,
                    ),

                    items: categoryMap.entries.map(
                      (item) {

                        return DropdownMenuItem<String>(
                          value: item.key,

                          child: Text(
                            item.value,

                            overflow:
                                TextOverflow.ellipsis,
                          ),
                        );
                      },
                    ).toList(),

                    onChanged: (value) {

                      if (value == null) return;

                      setState(() {
                        _selectedCategoryId =
                            value;
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // DATE DROPDOWN
  // ============================================================

  Widget _buildDateDropdown() {

    return _filterBox(
      child: Row(
        children: [

          Icon(
            Icons.calendar_month_outlined,

            color: _primary,

            size: 21,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(

                value: _selectedPeriod,

                isExpanded: true,

                isDense: true,

                dropdownColor: _surface,

                borderRadius:
                    BorderRadius.circular(14),

                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,

                  color: _secondaryText,
                ),

                style: TextStyle(
                  fontSize: 13,

                  color: _textColor,

                  fontWeight:
                      FontWeight.w600,
                ),

                items: _periods.map((period) {

                  return DropdownMenuItem<String>(
                    value: period,

                    child: Text(period),
                  );

                }).toList(),

                onChanged: _selectDatePeriod,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SELECTED DATE RANGE
  // ============================================================

  Widget _buildSelectedDateRange() {

    final range = _selectedDateRange!;

    final start =
        DateFormat('dd MMM yyyy').format(
      range.start,
    );

    final end =
        DateFormat('dd MMM yyyy').format(
      range.end,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 7),

      child: InkWell(
        onTap: () =>
            _selectDatePeriod('Custom range'),

        borderRadius:
            BorderRadius.circular(9),

        child: Container(
          width: double.infinity,

          padding:
              const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 9,
          ),

          decoration: BoxDecoration(
            color: _primary.withValues(
              alpha: 0.08,
            ),

            borderRadius:
                BorderRadius.circular(9),
          ),

          child: Row(
            children: [
              Icon(
                Icons.date_range_rounded,

                size: 17,

                color: _primary,
              ),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  '$start - $end',

                  style: TextStyle(
                    fontSize: 11,

                    color: _primary,

                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ),

              Icon(
                Icons.edit_calendar_outlined,

                color: _primary,

                size: 17,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // APPROVAL STATUS CHIPS
  // ============================================================

  Widget _buildStatusChips() {

    return Wrap(
      spacing: 7,

      runSpacing: 4,

      children: _statuses.entries.map(
        (item) {

          final selected =
              _selectedStatus == item.key;

          return ChoiceChip(
            label: Text(
              item.value,

              style: TextStyle(
                fontSize: 11.5,

                fontWeight:
                    selected
                        ? FontWeight.w700
                        : FontWeight.w500,

                color: selected
                    ? context.appOnPrimary
                    : _textColor,
              ),
            ),

            selected: selected,

            showCheckmark: false,

            selectedColor:
                context.appPrimary,

            backgroundColor: _surface,

            side: BorderSide(
              color: selected
                  ? context.appPrimary
                  : _border,
            ),

            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(30),
            ),

            visualDensity:
                VisualDensity.compact,

            onSelected: (_) {

              setState(() {
                _selectedStatus =
                    item.key;
              });
            },
          );
        },
      ).toList(),
    );
  }

  // ============================================================
  // SEARCH FIELD
  // ============================================================

  Widget _buildSearchField() {

    return TextField(
      controller: _searchController,

      textInputAction: TextInputAction.done,

      onChanged: (_) {
        setState(() {});
      },

      style: TextStyle(
        fontSize: 13,

        color: _textColor,
      ),

      decoration: InputDecoration(
        hintText: 'Search expenses...',

        hintStyle: TextStyle(
          fontSize: 12,

          color: _secondaryText,
        ),

        filled: true,

        fillColor:
            context.appBackground,

        isDense: true,

        prefixIcon: Icon(
          Icons.search_rounded,

          color: _primary,

          size: 21,
        ),

        suffixIcon:
            _searchController.text.isEmpty

                ? null

                : IconButton(
                    onPressed: () {

                      setState(() {
                        _searchController.clear();
                      });
                    },

                    icon: const Icon(
                      Icons.close_rounded,

                      size: 18,
                    ),
                  ),

        contentPadding:
            const EdgeInsets.symmetric(
          horizontal: 12,

          vertical: 13,
        ),

        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(11),

          borderSide: BorderSide(
            color: _border,
          ),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(11),

          borderSide: BorderSide(
            color: _border,
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(11),

          borderSide: BorderSide(
            color: _primary,

            width: 1.2,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // COMMON FILTER LABEL
  // ============================================================

  Widget _label(String text) {

    return Text(
      text,

      style: TextStyle(
        fontSize: 12,

        fontWeight: FontWeight.w700,

        color: _textColor,
      ),
    );
  }

  // ============================================================
  // COMMON FILTER BOX
  // ============================================================

  Widget _filterBox({
    required Widget child,
  }) {

    return Container(
      width: double.infinity,

      constraints: const BoxConstraints(
        minHeight: 48,
      ),

      padding:
          const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 12,
      ),

      decoration: BoxDecoration(
        color: context.appBackground,

        borderRadius:
            BorderRadius.circular(11),

        border: Border.all(
          color: _border,
        ),
      ),

      child: child,
    );
  }
}
