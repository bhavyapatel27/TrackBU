import '../models/bank_account.dart';
import '../models/category_item.dart';
import '../models/transaction_entry.dart';

enum BudgetStatus { ok, warning, exceeded }

class MonthlySummary {
  final double income;
  final double expense;
  final double investment;

  const MonthlySummary({
    required this.income,
    required this.expense,
    required this.investment,
  });

  double get netRemaining => income - expense - investment;
  double get totalOutflow => expense + investment;
}

class CategorySpendSummary {
  final CategoryItem category;
  final double spent;

  const CategorySpendSummary({
    required this.category,
    required this.spent,
  });

  double get budget => category.monthlyBudget;
  bool get hasBudget => budget > 0;
  double get remaining => budget - spent;
  double get progress => budget <= 0 ? 0.0 : (spent / budget);

  BudgetStatus get status {
    if (!hasBudget) return BudgetStatus.ok;
    if (progress >= 1.0) return BudgetStatus.exceeded;
    if (progress >= 0.75) return BudgetStatus.warning;
    return BudgetStatus.ok;
  }
}

/// Pure accounting engine for TrackBU.
class FinanceCalculator {
  /// Calculates live balances for every bank across all recorded history.
  static Map<int, double> calculateBankBalances({
    required List<BankAccount> banks,
    required List<TransactionEntry> transactions,
  }) {
    final balances = <int, double>{
      for (final b in banks)
        if (b.id != null) b.id!: b.openingBalance,
    };

    for (final tx in transactions) {
      switch (tx.type) {
        case TransactionType.income:
          balances[tx.bankId] = (balances[tx.bankId] ?? 0) + tx.amount;
          break;
        case TransactionType.expense:
        case TransactionType.investment:
          balances[tx.bankId] = (balances[tx.bankId] ?? 0) - tx.amount;
          break;
        case TransactionType.transfer:
          balances[tx.bankId] = (balances[tx.bankId] ?? 0) - tx.amount;
          if (tx.toBankId != null) {
            balances[tx.toBankId!] = (balances[tx.toBankId!] ?? 0) + tx.amount;
          }
          break;
      }
    }
    return balances;
  }

  /// Filters transactions matching [month]'s year and month.
  static List<TransactionEntry> transactionsForMonth(
    List<TransactionEntry> transactions,
    DateTime month,
  ) {
    return transactions
        .where((tx) =>
            tx.date.year == month.year && tx.date.month == month.month)
        .toList();
  }

  /// Calculates Income, Expense, and Investment totals for a given [month].
  /// Self-transfers are intentionally excluded from income/expense totals.
  static MonthlySummary calculateMonthlySummary({
    required List<TransactionEntry> transactions,
    required DateTime month,
  }) {
    double income = 0;
    double expense = 0;
    double investment = 0;

    for (final tx in transactionsForMonth(transactions, month)) {
      switch (tx.type) {
        case TransactionType.income:
          income += tx.amount;
          break;
        case TransactionType.expense:
          expense += tx.amount;
          break;
        case TransactionType.investment:
          investment += tx.amount;
          break;
        case TransactionType.transfer:
          break;
      }
    }

    return MonthlySummary(
      income: income,
      expense: expense,
      investment: investment,
    );
  }

  /// Summarizes spending or investing per category for [month].
  static List<CategorySpendSummary> categoryBreakdownForMonth({
    required List<CategoryItem> categories,
    required List<TransactionEntry> transactions,
    required DateTime month,
    required CategoryKind kind,
    bool includeZeroSpend = false,
  }) {
    final targetType = switch (kind) {
      CategoryKind.income => TransactionType.income,
      CategoryKind.expense => TransactionType.expense,
      CategoryKind.investment => TransactionType.investment,
    };

    final spentByCat = <int, double>{};
    for (final tx in transactionsForMonth(transactions, month)) {
      if (tx.type == targetType && tx.categoryId != null) {
        spentByCat[tx.categoryId!] =
            (spentByCat[tx.categoryId!] ?? 0) + tx.amount;
      }
    }

    final result = <CategorySpendSummary>[];
    for (final cat in categories.where((c) => c.kind == kind)) {
      final spent = spentByCat[cat.id] ?? 0.0;
      if (includeZeroSpend || spent > 0 || cat.monthlyBudget > 0) {
        result.add(CategorySpendSummary(category: cat, spent: spent));
      }
    }

    result.sort((a, b) => b.spent.compareTo(a.spent));
    return result;
  }
}
