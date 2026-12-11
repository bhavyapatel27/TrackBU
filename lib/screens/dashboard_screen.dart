import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/trackbu_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/bank_balance_card.dart';
import '../widgets/budget_progress_card.dart';
import '../widgets/donut_chart.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';

/// Clean Level-1 Dashboard showing monthly cashflow, user's banks, and budgets.
class DashboardScreen extends StatelessWidget {
  final void Function(int bankId)? onBankTapped;
  final VoidCallback? onSeeAllTransactions;
  final VoidCallback? onSeeAllBudgets;
  final VoidCallback? onOpenManage;

  const DashboardScreen({
    super.key,
    this.onBankTapped,
    this.onSeeAllTransactions,
    this.onSeeAllBudgets,
    this.onOpenManage,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackBuProvider>();
    final summary = provider.currentMonthSummary;
    final balances = provider.bankBalances;
    final expenseCats = provider.expenseBreakdown(includeZeroSpend: true);
    final recentTxs = provider.currentMonthTransactions.take(4).toList();
    final budgetLimit = provider.effectiveMonthlyBudget;
    final hidden = provider.hideBalances;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // Month Switcher
        _MonthSwitcher(
          month: provider.selectedMonth,
          onPrevious: provider.previousMonth,
          onNext: provider.nextMonth,
        ),
        const SizedBox(height: 12),

        // Monthly Cashflow Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F766E), Color(0xFF0E7490)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total Balance',
                style: TextStyle(color: Color(0xFFCCFBF1), fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                provider.displayAmount(provider.totalNetWorth),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _SummaryMetric(
                    label: 'Income',
                    value: provider.displayAmount(summary.income),
                    color: const Color(0xFF86EFAC),
                  ),
                  _SummaryMetric(
                    label: 'Expenses',
                    value: provider.displayAmount(summary.expense),
                    color: const Color(0xFFFCA5A5),
                  ),
                  _SummaryMetric(
                    label: 'Invested',
                    value: provider.displayAmount(summary.investment),
                    color: const Color(0xFFBAE6FD),
                  ),
                ],
              ),
              if (budgetLimit > 0) ...[
                const SizedBox(height: 14),
                const Divider(color: Colors.white24, height: 1),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        hidden
                            ? 'Monthly Budget: ₹ •••• / ₹ ••••'
                            : 'Monthly Budget: ${AppTheme.formatInr(summary.expense)} / ${AppTheme.formatInr(budgetLimit)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      '${((summary.expense / budgetLimit) * 100).round()}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (summary.expense / budgetLimit).clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: Colors.white24,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      summary.expense > budgetLimit
                          ? const Color(0xFFFCA5A5)
                          : const Color(0xFF86EFAC),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Bank Accounts Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              provider.banks.length == 1 ? 'Your Bank Account' : 'Your Bank Accounts',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            TextButton(
              onPressed: onOpenManage,
              child: const Text('+ Add Bank'),
            ),
          ],
        ),
        if (provider.banks.length == 1)
          BankBalanceCard(
            bank: provider.banks.first,
            balance: balances[provider.banks.first.id] ??
                provider.banks.first.openingBalance,
            hideBalance: hidden,
            onTap: provider.banks.first.id != null && onBankTapped != null
                ? () => onBankTapped!(provider.banks.first.id!)
                : null,
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: provider.banks.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
            ),
            itemBuilder: (context, index) {
              final bank = provider.banks[index];
              final bal = balances[bank.id] ?? bank.openingBalance;
              return BankBalanceCard(
                bank: bank,
                balance: bal,
                hideBalance: hidden,
                onTap: bank.id != null && onBankTapped != null
                    ? () => onBankTapped!(bank.id!)
                    : null,
              );
            },
          ),
        const SizedBox(height: 18),

        // Category Budgets & Breakdown
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Budgets & Spending',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            TextButton(
              onPressed: onSeeAllBudgets,
              child: const Text('All Budgets'),
            ),
          ],
        ),
        if (summary.expense > 0) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                DonutChart(
                  size: 124,
                  centerTitle: 'Spent',
                  centerValue: provider.displayAmount(summary.expense),
                  slices: expenseCats
                      .where((e) => e.spent > 0)
                      .map(
                        (e) => DonutSlice(
                          label: e.category.name,
                          value: e.spent,
                          color: Color(e.category.colorValue),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    children: expenseCats
                        .where((e) => e.spent > 0)
                        .take(4)
                        .map((item) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: Color(item.category.colorValue),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                item.category.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            Text(
                              provider.displayAmount(item.spent),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (expenseCats.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              'No expense categories yet. Tap "All Budgets" to add one.',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          )
        else
          ...expenseCats.take(3).map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BudgetProgressCard(
                    summary: item,
                    hideAmounts: hidden,
                    onTap: onSeeAllBudgets,
                  ),
                ),
              ),

        // Recent Transactions
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Activity',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            TextButton(
              onPressed: onSeeAllTransactions,
              child: const Text('See All'),
            ),
          ],
        ),
        if (recentTxs.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              'Tap + Add below to log a daily expense, income, or investment.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          )
        else
          ...recentTxs.map(
            (tx) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TransactionTile(
                entry: tx,
                bank: provider.bankById(tx.bankId),
                toBank: provider.bankById(tx.toBankId),
                category: provider.categoryById(tx.categoryId),
                hideAmount: hidden,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AddTransactionScreen(existing: tx),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MonthSwitcher extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  const _MonthSwitcher({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Text(
            AppTheme.formatMonthYear(month),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: Color(0xFF0F172A),
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFFCCFBF1), fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
