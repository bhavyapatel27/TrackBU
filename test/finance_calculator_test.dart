import 'package:flutter_test/flutter_test.dart';
import 'package:trackbu/models/bank_account.dart';
import 'package:trackbu/models/category_item.dart';
import 'package:trackbu/models/transaction_entry.dart';
import 'package:trackbu/services/finance_calculator.dart';

void main() {
  final banks = [
    const BankAccount(id: 1, name: 'Salary Bank', openingBalance: 1000, colorValue: 0xFF0F766E),
    const BankAccount(id: 2, name: 'UPI Bank', openingBalance: 500, colorValue: 0xFF0284C7),
    const BankAccount(id: 3, name: 'Savings', openingBalance: 0, colorValue: 0xFF7C3AED),
    const BankAccount(id: 4, name: 'Invest Bank', openingBalance: 0, colorValue: 0xFFD97706),
  ];

  final categories = [
    const CategoryItem(id: 10, name: 'Salary', kind: CategoryKind.income, colorValue: 0xFF16A34A, iconCodePoint: 1),
    const CategoryItem(id: 11, name: 'Food', kind: CategoryKind.expense, colorValue: 0xFFEA580C, iconCodePoint: 3, monthlyBudget: 6000),
    const CategoryItem(id: 12, name: 'Petrol', kind: CategoryKind.expense, colorValue: 0xFF2563EB, iconCodePoint: 4, monthlyBudget: 2000),
    const CategoryItem(id: 13, name: 'Mutual Funds', kind: CategoryKind.investment, colorValue: 0xFF0284C7, iconCodePoint: 9, monthlyBudget: 5000),
  ];

  test('calculates bank balances, self-transfers, and separates investments from expenses', () {
    final now = DateTime(2026, 12, 10);
    final txs = [
      // +50,000 salary to Bank 1
      TransactionEntry(
        id: 1,
        type: TransactionType.income,
        amount: 50000,
        bankId: 1,
        categoryId: 10,
        date: now,
        createdAt: now,
      ),
      // Transfer 10,000 from Bank 1 -> Bank 2
      TransactionEntry(
        id: 2,
        type: TransactionType.transfer,
        amount: 10000,
        bankId: 1,
        toBankId: 2,
        date: now,
        createdAt: now,
      ),
      // 200 Food from Bank 2
      TransactionEntry(
        id: 3,
        type: TransactionType.expense,
        amount: 200,
        bankId: 2,
        categoryId: 11,
        date: now,
        createdAt: now,
      ),
      // 1,600 Petrol from Bank 2 (80% of 2,000 budget -> warning)
      TransactionEntry(
        id: 4,
        type: TransactionType.expense,
        amount: 1600,
        bankId: 2,
        categoryId: 12,
        date: now,
        createdAt: now,
      ),
      // 5,000 Mutual Fund from Bank 1
      TransactionEntry(
        id: 5,
        type: TransactionType.investment,
        amount: 5000,
        bankId: 1,
        categoryId: 13,
        date: now,
        createdAt: now,
      ),
    ];

    final balances = FinanceCalculator.calculateBankBalances(
      banks: banks,
      transactions: txs,
    );

    // Bank 1: 1000 + 50000 - 10000 - 5000 = 36000
    expect(balances[1], 36000);
    // Bank 2: 500 + 10000 - 200 - 1600 = 8700
    expect(balances[2], 8700);
    expect(balances[3], 0);
    expect(balances[4], 0);

    final summary = FinanceCalculator.calculateMonthlySummary(
      transactions: txs,
      month: now,
    );
    expect(summary.income, 50000);
    expect(summary.expense, 1800);
    expect(summary.investment, 5000);
    expect(summary.netRemaining, 43200);

    final expenseBreakdown = FinanceCalculator.categoryBreakdownForMonth(
      categories: categories,
      transactions: txs,
      month: now,
      kind: CategoryKind.expense,
    );
    final petrol = expenseBreakdown.firstWhere((e) => e.category.id == 12);
    final food = expenseBreakdown.firstWhere((e) => e.category.id == 11);
    expect(petrol.status, BudgetStatus.warning);
    expect(food.status, BudgetStatus.ok);
    expect(food.remaining, 5800);
  });
}
