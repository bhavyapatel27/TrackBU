import 'package:flutter_test/flutter_test.dart';
import 'package:trackbu/models/bank_account.dart';
import 'package:trackbu/models/category_item.dart';
import 'package:trackbu/models/transaction_entry.dart';
import 'package:trackbu/services/export_service.dart';

void main() {
  test('builds valid CSV and round-trips JSON backup', () {
    final banks = [
      const BankAccount(id: 1, name: 'HDFC, Main', openingBalance: 1000, colorValue: 0xFF0F766E),
      const BankAccount(id: 2, name: 'SBI UPI', openingBalance: 0, colorValue: 0xFF0284C7),
    ];
    final categories = [
      const CategoryItem(id: 1, name: 'Food', kind: CategoryKind.expense, colorValue: 0xFFEA580C, iconCodePoint: 3, monthlyBudget: 6000),
    ];
    final now = DateTime(2026, 12, 11);
    final txs = [
      TransactionEntry(
        id: 1,
        type: TransactionType.expense,
        amount: 200,
        bankId: 2,
        categoryId: 1,
        date: now,
        note: 'Tea, snacks',
        createdAt: now,
      ),
    ];

    final csv = ExportService.buildCsv(
      transactions: txs,
      banks: banks,
      categories: categories,
    );
    expect(csv, contains('Date,Type,Amount,Bank,To Bank,Category,Note'));
    expect(csv, contains('"Tea, snacks"'));

    final jsonText = ExportService.buildJsonBackup(
      banks: banks,
      categories: categories,
      transactions: txs,
      overallMonthlyBudget: 25000,
    );
    final restored = ExportService.parseJsonBackup(jsonText);
    expect(restored.banks.length, 2);
    expect(restored.categories.length, 1);
    expect(restored.transactions.length, 1);
    expect(restored.overallMonthlyBudget, 25000);
  });
}
