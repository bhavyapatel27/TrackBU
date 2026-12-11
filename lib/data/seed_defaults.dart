import '../models/bank_account.dart';
import '../models/category_item.dart';

/// Starter banks and categories seeded on first launch.
class SeedDefaults {
  static List<BankAccount> defaultBanks() {
    return const [
      BankAccount(
        name: 'Bank 1 (Salary)',
        openingBalance: 0,
        colorValue: 0xFF0F766E,
        accountHint: 'Primary salary account',
        sortOrder: 0,
      ),
      BankAccount(
        name: 'Bank 2 (UPI / Daily)',
        openingBalance: 0,
        colorValue: 0xFF0284C7,
        accountHint: 'Food & daily expenses',
        sortOrder: 1,
      ),
      BankAccount(
        name: 'Bank 3 (Savings)',
        openingBalance: 0,
        colorValue: 0xFF7C3AED,
        accountHint: 'Emergency & home transfers',
        sortOrder: 2,
      ),
      BankAccount(
        name: 'Bank 4 (Investments)',
        openingBalance: 0,
        colorValue: 0xFFD97706,
        accountHint: 'Mutual funds & stocks',
        sortOrder: 3,
      ),
    ];
  }

  static List<CategoryItem> defaultCategories() {
    return const [
      // Income
      CategoryItem(
        name: 'Salary',
        kind: CategoryKind.income,
        colorValue: 0xFF16A34A,
        iconCodePoint: 1,
        sortOrder: 0,
      ),
      CategoryItem(
        name: 'Bonus / Other',
        kind: CategoryKind.income,
        colorValue: 0xFF0F766E,
        iconCodePoint: 2,
        sortOrder: 1,
      ),

      // Expenses
      CategoryItem(
        name: 'Food & Dining',
        kind: CategoryKind.expense,
        colorValue: 0xFFEA580C,
        iconCodePoint: 3,
        monthlyBudget: 6000,
        sortOrder: 0,
      ),
      CategoryItem(
        name: 'Petrol & Travel',
        kind: CategoryKind.expense,
        colorValue: 0xFF2563EB,
        iconCodePoint: 4,
        monthlyBudget: 2000,
        sortOrder: 1,
      ),
      CategoryItem(
        name: 'Hostel & Rent',
        kind: CategoryKind.expense,
        colorValue: 0xFF4F46E5,
        iconCodePoint: 5,
        monthlyBudget: 8000,
        sortOrder: 2,
      ),
      CategoryItem(
        name: 'Sent Home',
        kind: CategoryKind.expense,
        colorValue: 0xFF7C3AED,
        iconCodePoint: 6,
        monthlyBudget: 10000,
        sortOrder: 3,
      ),
      CategoryItem(
        name: 'Shopping & Misc',
        kind: CategoryKind.expense,
        colorValue: 0xFFDB2777,
        iconCodePoint: 7,
        monthlyBudget: 3000,
        sortOrder: 4,
      ),
      CategoryItem(
        name: 'Bills & Health',
        kind: CategoryKind.expense,
        colorValue: 0xFFDC2626,
        iconCodePoint: 8,
        monthlyBudget: 2000,
        sortOrder: 5,
      ),

      // Investments
      CategoryItem(
        name: 'Mutual Funds',
        kind: CategoryKind.investment,
        colorValue: 0xFF0284C7,
        iconCodePoint: 9,
        monthlyBudget: 5000,
        sortOrder: 0,
      ),
      CategoryItem(
        name: 'Stocks',
        kind: CategoryKind.investment,
        colorValue: 0xFF0F766E,
        iconCodePoint: 10,
        monthlyBudget: 3000,
        sortOrder: 1,
      ),
      CategoryItem(
        name: 'Other Savings',
        kind: CategoryKind.investment,
        colorValue: 0xFF16A34A,
        iconCodePoint: 11,
        sortOrder: 2,
      ),
    ];
  }
}
