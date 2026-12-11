import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/category_item.dart';
import '../providers/trackbu_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/budget_progress_card.dart';

/// Monthly Budgets & Investment Goals screen.
class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  Future<void> _editOverallBudget(
    BuildContext context,
    TrackBuProvider provider,
  ) async {
    final controller = TextEditingController(
      text: provider.overallMonthlyBudget > 0
          ? provider.overallMonthlyBudget.round().toString()
          : '',
    );
    final updated = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Overall Monthly Expense Budget'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          decoration: const InputDecoration(
            labelText: 'Monthly Limit (₹)',
            prefixText: '₹ ',
            hintText: 'e.g., 30000 (0 to disable)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(controller.text.trim()) ?? 0;
              Navigator.pop(ctx, val);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (updated != null) {
      await provider.setOverallMonthlyBudget(updated);
    }
  }

  Future<void> _editCategoryBudget(
    BuildContext context,
    TrackBuProvider provider,
    CategoryItem category,
  ) async {
    final controller = TextEditingController(
      text: category.monthlyBudget > 0
          ? category.monthlyBudget.round().toString()
          : '',
    );
    final isInvestment = category.kind == CategoryKind.investment;
    final updated = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${category.name} ${isInvestment ? 'Goal' : 'Budget'}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          decoration: InputDecoration(
            labelText: isInvestment
                ? 'Monthly Investment Target (₹)'
                : 'Monthly Spend Limit (₹)',
            prefixText: '₹ ',
            hintText: '0 to clear',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(controller.text.trim()) ?? 0;
              Navigator.pop(ctx, val);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (updated != null) {
      await provider.saveCategory(category.copyWith(monthlyBudget: updated));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackBuProvider>();
    final summary = provider.currentMonthSummary;
    final expenseBudgets = provider.expenseBreakdown(includeZeroSpend: true);
    final investmentGoals = provider.investmentBreakdown(includeZeroSpend: true);
    final overallLimit = provider.overallMonthlyBudget;
    final totalCategoryLimits = expenseBudgets.fold<double>(
      0,
      (sum, e) => sum + e.budget,
    );

    final overallProgress =
        overallLimit > 0 ? (summary.expense / overallLimit) : 0.0;
    final overallColor = overallProgress >= 1.0
        ? AppTheme.budgetOverColor
        : (overallProgress >= 0.75
            ? AppTheme.budgetWarnColor
            : AppTheme.budgetOkColor);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // Month Switcher
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: provider.previousMonth,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(
                AppTheme.formatMonthYear(provider.selectedMonth),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              IconButton(
                onPressed: provider.nextMonth,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Overall Budget Card
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _editOverallBudget(context, provider),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Overall Expense Budget',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        'Edit',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (overallLimit > 0) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${AppTheme.formatInr(summary.expense)} spent',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Limit: ${AppTheme.formatInr(overallLimit)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: overallProgress.clamp(0.0, 1.0),
                        minHeight: 9,
                        backgroundColor: const Color(0xFFF1F5F9),
                        valueColor: AlwaysStoppedAnimation<Color>(overallColor),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      overallLimit - summary.expense >= 0
                          ? '${AppTheme.formatInr(overallLimit - summary.expense)} remaining this month'
                          : 'Exceeded by ${AppTheme.formatInr(summary.expense - overallLimit)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: overallColor,
                      ),
                    ),
                  ] else
                    Text(
                      'Tap to set an overall monthly spending limit.',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  if (totalCategoryLimits > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Sum of category budgets: ${AppTheme.formatInr(totalCategoryLimits)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Expense Category Budgets
        const Text(
          'Expense Category Budgets',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Tap any category to set or update its monthly limit.',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 10),
        ...expenseBudgets.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BudgetProgressCard(
              summary: item,
              onTap: () =>
                  _editCategoryBudget(context, provider, item.category),
            ),
          ),
        ),

        const SizedBox(height: 14),
        const Text(
          'Monthly Investment Targets',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Track Mutual Funds & Stocks separately from expenses.',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 10),
        ...investmentGoals.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BudgetProgressCard(
              summary: item,
              onTap: () =>
                  _editCategoryBudget(context, provider, item.category),
            ),
          ),
        ),
      ],
    );
  }
}
