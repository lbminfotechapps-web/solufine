import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/running_expense_list_entity.dart';
import 'package:solufine/core/theme/app_dynamic_colors.dart';

class ExpenseSummaryCard extends StatelessWidget {
  final List<RunningExpenseListEntity> expenses;

  const ExpenseSummaryCard({super.key, required this.expenses});

  String _currency(double value) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    ).format(value);
  }

  double _sum(Iterable<RunningExpenseListEntity> records) {
    return records.fold<double>(0, (total, item) => total + item.amount);
  }

  @override
  Widget build(BuildContext context) {
    final totalAmount = _sum(expenses);

    final approvedAmount = _sum(expenses.where((e) => e.isApproved));

    final pendingAmount = _sum(expenses.where((e) => e.isPending));

    final cancelledAmount = _sum(expenses.where((e) => e.isCancelled));

    final otherAmount = _sum(
      expenses.where((e) => !e.isApproved && !e.isPending && !e.isCancelled),
    );

    final otherCount = expenses
        .where((e) => !e.isApproved && !e.isPending && !e.isCancelled)
        .length;

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.appPrimary,
            Color.lerp(context.appPrimary, context.appOnPrimary, 0.10)!,
          ],
        ),

        borderRadius: BorderRadius.circular(20),

        boxShadow: [
          BoxShadow(
            color: context.appPrimary.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      'TOTAL LOADED EXPENSES',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.2,
                        color: context.appOnPrimary.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      _currency(totalAmount),

                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: context.appOnPrimary,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      '${expenses.length} loaded records',
                      style: TextStyle(
                        fontSize: 11,
                        color: context.appOnPrimary.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                width: 46,
                height: 46,

                decoration: BoxDecoration(
                  color: context.appOnPrimary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),

                child: Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 26,
                  color: context.appOnPrimary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Divider(
            height: 1,
            color: context.appOnPrimary.withValues(alpha: 0.20),
          ),

          const SizedBox(height: 10),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Expanded(
                child: _summaryItem(
                  context,
                  title: 'Approved',
                  amount: approvedAmount,
                  icon: Icons.check_circle_outline,
                  color: context.appOnPrimary,
                ),
              ),

              const SizedBox(width: 5),

              Expanded(
                child: _summaryItem(
                  context,
                  title: 'Pending',
                  amount: pendingAmount,
                  icon: Icons.access_time_rounded,
                  color: context.appOnPrimary,
                ),
              ),

              const SizedBox(width: 5),

              Expanded(
                child: _summaryItem(
                  context,
                  title: 'Cancelled',
                  amount: cancelledAmount,
                  icon: Icons.cancel_outlined,
                  color: context.appOnPrimary,
                ),
              ),
            ],
          ),

          if (otherCount > 0) ...[
            const SizedBox(height: 10),

            Text(
              'Other statuses ($otherCount): '
              '${_currency(otherAmount)}',

              style: TextStyle(
                color: context.appOnPrimary.withValues(alpha: 0.8),
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _summaryItem(
    BuildContext context, {
    required String title,
    required double amount,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 13),

            const SizedBox(width: 4),

            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 5),

        Text(
          _currency(amount),

          style: TextStyle(
            color: context.appOnPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
