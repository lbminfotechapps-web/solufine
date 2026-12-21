import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:solufine/features/assign_target_point_wise/domain/entities/target_group_entity.dart';

class SalesGroupTile extends StatelessWidget {
  const SalesGroupTile({super.key, required this.group});

  final TargetGroupEntity group;
  static final _amount = NumberFormat('#,##,##0.##', 'en_IN');

  String _money(String? raw) {
    final value = num.tryParse(raw?.trim() ?? '');
    if (value == null || !value.isFinite) return '—';
    return '₹${_amount.format(value)}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final outline = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: colors.outlineVariant),
    );
    final points = group.groupPointsValue;
    final label = points == points.truncateToDouble()
        ? points.toStringAsFixed(0)
        : points.toStringAsFixed(2);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        shape: outline,
        collapsedShape: outline,
        clipBehavior: Clip.antiAlias,
        collapsedBackgroundColor: colors.surface,
        backgroundColor: colors.surface,
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        iconColor: colors.primary,
        leading: CircleAvatar(
          radius: 19,
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
          child: Icon(Icons.layers_outlined, size: 21),
        ),
        title: Text(
          'Group ${group.groupType}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              _money(group.pointAssign),
              style: TextStyle(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                child: Text(
                  '$label pts',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
        children: [
          Divider(height: 12, color: colors.outlineVariant),
          _line(
            Icons.local_shipping_outlined,
            'Dispatch',
            group.dispatchAmount,
            colors.primary,
          ),
          _line(
            Icons.assignment_return_outlined,
            'Sales Return',
            group.returnAmount,
            colors.tertiary,
          ),
          _line(
            Icons.remove_circle_outline,
            'Deduction',
            group.deductionAmount,
            colors.error,
          ),
        ],
      ),
    );
  }

  Widget _line(IconData icon, String title, String? raw, Color accent) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Icon(icon, color: accent, size: 17),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(title)),
          Flexible(
            child: Text(
              _money(raw),
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
