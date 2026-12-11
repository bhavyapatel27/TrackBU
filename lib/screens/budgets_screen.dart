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
            hintText: '0 to auto-sum categories',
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

  Future<void> _addCategoryDialog(
    BuildContext context,
    TrackBuProvider provider,
  ) async {
    final nameCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();
    CategoryKind kind = CategoryKind.expense;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Category & Budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Expense'),
                    selected: kind == CategoryKind.expense,
                    onSelected: (_) =>
                        setState(() => kind = CategoryKind.expense),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Investment'),
                    selected: kind == CategoryKind.investment,
                    onSelected: (_) =>
                        setState(() => kind = CategoryKind.investment),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Category Name',
                  hintText: 'e.g., Food, Travel, Mutual Funds',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: budgetCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: kind == CategoryKind.investment
                      ? 'Monthly Goal (₹)'
                      : 'Monthly Budget (₹)',
                  prefixText: '₹ ',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final budget = double.tryParse(budgetCtrl.text.trim()) ?? 0;
      await provider.saveCategory(
        CategoryItem(
          name: nameCtrl.text.trim(),
          kind: kind,
          colorValue: kind == CategoryKind.investment ? 0xFF0284C7 : 0xFFEA580C,
          iconCodePoint: kind == CategoryKind.investment ? 9 : 3,
          monthlyBudget: budget,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackBuProvider>();
    final summary = provider.currentMonthSummary;
    final expenseBudgets = provider.expenseBreakdown(includeZeroSpend: true);
    final investmentGoals = provider.investmentBreakdown(includeZeroSpend: true);
    final effectiveLimit = provider.effectiveMonthlyBudget;
    final hidden = provider.hideBalances;

    final overallProgress =
        effectiveLimit > 0 ? (summary.expense / effectiveLimit) : 0.0;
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
                  if (effectiveLimit > 0) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${provider.displayAmount(summary.expense)} spent',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Limit: ${provider.displayAmount(effectiveLimit)}',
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
                      hidden
                          ? '••••'
                          : (effectiveLimit - summary.expense >= 0
                              ? '${AppTheme.formatInr(effectiveLimit - summary.expense)} remaining this month'
                              : 'Exceeded by ${AppTheme.formatInr(summary.expense - effectiveLimit)}'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: overallColor,
                      ),
                    ),
                  ] else
                    Text(
                      'Tap to set an overall monthly spending limit (or add category budgets below).',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Expense Category Budgets
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Expense Budgets',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            TextButton.icon(
              onPressed: () => _addCategoryDialog(context, provider),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Category'),
            ),
          ],
        ),
        if (expenseBudgets.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'No expense categories added yet. Tap "+ Add Category" above.',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          )
        else
          ...expenseBudgets.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: BudgetProgressCard(
                summary: item,
                hideAmounts: hidden,
                onTap: () =>
                    _editCategoryBudget(context, provider, item.category),
              ),
            ),
          ),

        if (investmentGoals.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'Investment Targets',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          ...investmentGoals.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: BudgetProgressCard(
                summary: item,
                hideAmounts: hidden,
                onTap: () =>
                    _editCategoryBudget(context, provider, item.category),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
