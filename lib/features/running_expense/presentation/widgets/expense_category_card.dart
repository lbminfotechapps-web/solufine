import 'package:flutter/material.dart';

import '../../domain/entities/expense_category_entity.dart';
import 'expense_style.dart';

class ExpenseCategoryCard extends StatelessWidget {
  final ExpenseCategoryEntity category;
  final bool isSelected;
  final VoidCallback? onTap;

  const ExpenseCategoryCard({
    super.key,
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  // ============================================================
  // DEFAULT ICON
  // ============================================================

  Widget _defaultIcon(Color color) {
    return Center(
      child: Icon(
        ExpenseStyle.categoryIcon(category.expenseName),
        color: color,
        size: 22,
      ),
    );
  }

  // ============================================================
  // CATEGORY IMAGE
  // ============================================================

  Widget _buildImage(Color color) {
    final imageUrl = category.expenseImage.trim();
    final uri = Uri.tryParse(imageUrl);

    final validImage = uri != null &&
        uri.host.isNotEmpty &&
        (uri.scheme == 'http' || uri.scheme == 'https');

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,

      child: validImage
          ? Image.network(
              imageUrl,
              width: 32,
              height: 32,
              fit: BoxFit.cover,

              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;

                return Center(
                  child: SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: color,
                    ),
                  ),
                );
              },

              errorBuilder: (_, __, ___) {
                return _defaultIcon(color);
              },
            )
          : _defaultIcon(color),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final isDark = theme.brightness == Brightness.dark;

    final primary = isDark
        ? const Color(0xFF8ED8AC)
        : ExpenseStyle.primary;

    final categoryName = ExpenseStyle.titleCase(
      category.expenseName,
    );

    return Tooltip(
      message: categoryName,

      child: Semantics(
        button: true,
        selected: isSelected,

        child: Material(
          color: Colors.transparent,

          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),

            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),

              padding: const EdgeInsets.all(5),

              decoration: BoxDecoration(
                color: isSelected
                    ? Color.alphaBlend(
                        primary.withValues(alpha: 0.12),
                        colors.surface,
                      )
                    : isDark
                        ? colors.surfaceContainerHighest
                        : ExpenseStyle.background,

                borderRadius: BorderRadius.circular(12),

                border: Border.all(
                  color: isSelected
                      ? primary
                      : colors.outlineVariant.withValues(
                          alpha: 0.65,
                        ),
                  width: isSelected ? 1.4 : 1,
                ),
              ),

              child: Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisAlignment:
                          MainAxisAlignment.center,

                      children: [
                        _buildImage(
                          isSelected
                              ? primary
                              : colors.onSurfaceVariant,
                        ),

                        const SizedBox(height: 4),

                        Flexible(
                          child: Text(
                            categoryName,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,

                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.15,

                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,

                              color: isSelected
                                  ? primary
                                  : colors.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (isSelected)
                    Positioned(
                      top: 0,
                      right: 0,

                      child: Icon(
                        Icons.check_circle_rounded,
                        color: primary,
                        size: 14,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}