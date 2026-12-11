import 'package:flutter/material.dart';

import '../services/finance_calculator.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

/// Displays a category's monthly spend against its budget with status color.
class BudgetProgressCard extends StatelessWidget {
  final CategorySpendSummary summary;
  final bool hideAmounts;
  final VoidCallback? onTap;

  const BudgetProgressCard({
    super.key,
    required this.summary,
    this.hideAmounts = false,
    this.onTap,
  });

  Color _statusColor() {
    switch (summary.status) {
      case BudgetStatus.ok:
        return AppTheme.budgetOkColor;
      case BudgetStatus.warning:
        return AppTheme.budgetWarnColor;
      case BudgetStatus.exceeded:
        return AppTheme.budgetOverColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final catColor = Color(summary.category.colorValue);
    final barColor = summary.hasBudget ? _statusColor() : catColor;
    final clampedRatio = summary.progress.clamp(0.0, 1.0);
    final pct = (summary.progress * 100).round();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: catColor.withAlpha(30),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      AppIcons.resolve(summary.category.iconCodePoint),
                      color: catColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          summary.category.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hideAmounts
                              ? (summary.hasBudget ? '₹ •••• of ₹ ••••' : '₹ •••• spent')
                              : (summary.hasBudget
                                  ? '${AppTheme.formatInr(summary.spent)} of ${AppTheme.formatInr(summary.budget)}'
                                  : '${AppTheme.formatInr(summary.spent)} spent (no limit)'),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (summary.hasBudget)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: barColor.withAlpha(28),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        hideAmounts
                            ? '•••'
                            : (summary.remaining >= 0
                                ? '${AppTheme.formatInr(summary.remaining)} left'
                                : 'Over ${AppTheme.formatInr(summary.remaining.abs())}'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: barColor,
                        ),
                      ),
                    )
                  else if (onTap != null)
                    Text(
                      'Set limit',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                ],
              ),
              if (summary.hasBudget) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: clampedRatio,
                    minHeight: 7,
                    backgroundColor: const Color(0xFFF1F5F9),
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '$pct% used',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
