import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackbu/data/database_helper.dart';
import 'package:trackbu/models/transaction_entry.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('seeds 4 default banks, categories, and persists transactions', () async {
    final tempDir = Directory.systemTemp.createTempSync('trackbu_db_test_');
    final dbFile = p.join(tempDir.path, 'test.db');
    final db = DatabaseHelper(dbPathOverride: dbFile);

    try {
      final banks = await db.getBanks();
      final categories = await db.getCategories();

      expect(banks.length, 4);
      expect(categories.isNotEmpty, true);

      final now = DateTime(2026, 12, 11);
      final id = await db.insertTransaction(
        TransactionEntry(
          type: TransactionType.expense,
          amount: 200,
          bankId: banks.first.id!,
          categoryId: categories.firstWhere((c) => c.name == 'Food & Dining').id,
          date: now,
          note: 'Hostel lunch',
          createdAt: now,
        ),
      );

      expect(id, greaterThan(0));
      final loaded = await db.getTransactions();
      expect(loaded.length, 1);
      expect(loaded.first.note, 'Hostel lunch');
      expect(await db.isBankUsed(banks.first.id!), true);
    } finally {
      await db.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    }
  });
}
