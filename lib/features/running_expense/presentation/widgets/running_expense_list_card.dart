import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/running_expense_list_entity.dart';
import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'expense_style.dart';

class RunningExpenseListCard extends StatelessWidget {
  final RunningExpenseListEntity expense;
  final VoidCallback onTap;

  // Optional: supplied by the list page only for reviewable expenses.
  final Widget? actions;

  const RunningExpenseListCard({
    super.key,
    required this.expense,
    required this.onTap,
    this.actions,
  });

  // Keep the existing entity-based status logic.
  Color _statusColor(BuildContext context) {
    if (expense.isApproved) {
      return context.appSuccess;
    }

    if (expense.isPending) {
      return context.appWarning;
    }

    if (expense.isCancelled || expense.isRejected) {
      return context.appError;
    }

    return context.appSubText;
  }

  IconData _statusIcon() {
    if (expense.isApproved) {
      return Icons.check_circle_outline;
    }

    if (expense.isPending) {
      return Icons.access_time_rounded;
    }

    if (expense.isCancelled || expense.isRejected) {
      return Icons.cancel_outlined;
    }

    return Icons.info_outline;
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.appPrimary;
    final statusColor = _statusColor(context);
    final cardColor = Color.alphaBlend(
      primary.withValues(alpha: 0.05),
      context.appCard,
    );

    final amount = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    ).format(expense.amount);

    final date = expense.expenseDateTime == null
        ? 'Date unavailable'
        : DateFormat('dd MMM yyyy').format(expense.expenseDateTime!);

    final category = ExpenseStyle.titleCase(expense.categoryName);
    final hasActions = expense.canReview && actions != null;

    final categoryIcon = Container(
      width: 41,
      height: 41,
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        ExpenseStyle.categoryIcon(expense.categoryName),
        color: primary,
        size: 22,
      ),
    );

    final expenseInfo = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          category.isEmpty ? 'Expense' : category,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: context.appOnCard,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (expense.expenseBy.trim().isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            expense.expenseBy,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: context.appSubText),
          ),
        ],
      ],
    );

    final amountAndFiles = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          amount,
          textAlign: TextAlign.end,
          style: TextStyle(
            color: context.appOnCard,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.attach_file_rounded, size: 13, color: primary),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                '${expense.attachmentCount} ${expense.attachmentCount == 1 ? 'file' : 'files'}',
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 10.5, color: context.appSubText),
              ),
            ),
          ],
        ),
      ],
    );

    return Material(
      color: cardColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: context.appBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tapping the content opens the existing details bottom sheet.
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // TOP ROW: Expense date + approval status.
                  Row(
                    children: [
                      Expanded(
                        flex: 6,
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 13,
                              color: primary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                date,
                                style: TextStyle(
                                  color: context.appSubText,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 4,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _statusIcon(),
                                  size: 12,
                                  color: statusColor,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    expense.statusName,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: statusColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // SECOND ROW: Category, employee name, amount and files.
                  // A narrow screen or larger text uses a stacked layout.
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final scale =
                          MediaQuery.textScalerOf(context).scale(14) / 14;
                      if (constraints.maxWidth < 260 * scale || scale > 1.3) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                categoryIcon,
                                const SizedBox(width: 9),
                                Expanded(child: expenseInfo),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: context.appSubText,
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            Align(
                              alignment: Alignment.centerRight,
                              child: amountAndFiles,
                            ),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          categoryIcon,
                          const SizedBox(width: 9),
                          Expanded(flex: 5, child: expenseInfo),
                          const SizedBox(width: 7),
                          Expanded(flex: 4, child: amountAndFiles),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: context.appSubText,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // APPROVAL FOOTER INSIDE THE SAME CARD.
          // It is outside the content InkWell, so button taps do not open
          // the details sheet.
          if (hasActions) ...[
            Divider(
              height: 1,
              color: context.appBorder.withValues(alpha: 0.65),
            ),
            Ink(
              color: primary.withValues(alpha: 0.06),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 3, 10, 3),
                child: actions!,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
