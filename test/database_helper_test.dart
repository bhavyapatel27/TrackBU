import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackbu/data/database_helper.dart';
import 'package:trackbu/data/trackbu_repository.dart';
import 'package:trackbu/models/bank_account.dart';
import 'package:trackbu/models/category_item.dart';
import 'package:trackbu/models/transaction_entry.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('fresh DB starts empty for guided onboarding and persists user data', () async {
    final tempDir = Directory.systemTemp.createTempSync('trackbu_db_test_');
    final dbFile = p.join(tempDir.path, 'test.db');
    final db = DatabaseHelper(dbPathOverride: dbFile);

    try {
      expect(await db.getBanks(), isEmpty);
      expect(await db.getCategories(), isEmpty);
      expect(
        await db.getBoolSetting('onboarding_completed', defaultValue: true),
        false,
      );

      final bankId = await db.insertBank(
        const BankAccount(name: 'HDFC Salary', colorValue: 0xFF0F766E),
      );
      final catId = await db.insertCategory(
        const CategoryItem(
          name: 'Food & Drinks',
          kind: CategoryKind.expense,
          colorValue: 0xFFEA580C,
          iconCodePoint: 3,
          monthlyBudget: 6000,
        ),
      );

      final now = DateTime(2026, 12, 11);
      await db.insertTransaction(
        TransactionEntry(
          type: TransactionType.expense,
          amount: 200,
          bankId: bankId,
          categoryId: catId,
          date: now,
          note: 'Hostel lunch',
          createdAt: now,
        ),
      );
      await db.setBoolSetting('onboarding_completed', true);

      expect((await db.getBanks()).length, 1);
      expect((await db.getCategories()).length, 1);
      expect((await db.getTransactions()).length, 1);
      expect(await db.isBankUsed(bankId), true);
      expect(await db.getBoolSetting('onboarding_completed'), true);

      await db.resetAllData();
      expect(await db.getBanks(), isEmpty);
      expect(await db.getCategories(), isEmpty);
      expect(await db.getTransactions(), isEmpty);
      expect(await db.getBoolSetting('onboarding_completed'), false);

      // Verify SqliteRepository wrapper
      final repo = SqliteRepository(dbHelper: db);
      final bId = await repo.saveBank(
        const BankAccount(name: 'SBI UPI', colorValue: 0xFF0284C7),
      );
      await repo.setOnboardingCompleted(true);
      final snap = await repo.loadAll();
      expect(snap.banks.length, 1);
      expect(snap.banks.first.id, bId);
      expect(snap.onboardingCompleted, true);
    } finally {
      await db.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    }
  });
}
