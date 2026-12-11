import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/bank_account.dart';
import '../models/category_item.dart';
import '../models/transaction_entry.dart';

/// Local SQLite storage engine for TrackBU.
/// Fresh installs start empty so the user goes through guided setup first.
class DatabaseHelper {
  DatabaseHelper({this.dbPathOverride});

  final String? dbPathOverride;
  Database? _db;

  static const int _schemaVersion = 2;
  static const String _defaultDbName = 'trackbu_v1.db';

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final path = dbPathOverride ??
        p.join(await getDatabasesPath(), _defaultDbName);

    return openDatabase(
      path,
      version: _schemaVersion,
      onCreate: (db, version) async {
        await _createSchema(db);
        await _initDefaultSettings(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          final bankCount = Sqflite.firstIntValue(
                await db.rawQuery('SELECT COUNT(*) FROM banks'),
              ) ??
              0;
          await db.insert(
            'app_settings',
            {
              'key': 'onboarding_completed',
              'value': bankCount > 0 ? 'true' : 'false',
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
          await db.insert(
            'app_settings',
            {'key': 'biometric_lock', 'value': 'false'},
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
          await db.insert(
            'app_settings',
            {'key': 'hide_balances', 'value': 'false'},
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      },
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE banks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        opening_balance REAL NOT NULL DEFAULT 0,
        color_value INTEGER NOT NULL,
        account_hint TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        kind TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        icon_code_point INTEGER NOT NULL,
        monthly_budget REAL NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        bank_id INTEGER NOT NULL,
        to_bank_id INTEGER,
        category_id INTEGER,
        date_iso TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        created_at_iso TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> _initDefaultSettings(Database db) async {
    final batch = db.batch();
    batch.insert('app_settings', {
      'key': 'overall_monthly_budget',
      'value': '0',
    });
    batch.insert('app_settings', {
      'key': 'onboarding_completed',
      'value': 'false',
    });
    batch.insert('app_settings', {
      'key': 'biometric_lock',
      'value': 'false',
    });
    batch.insert('app_settings', {
      'key': 'hide_balances',
      'value': 'false',
    });
    await batch.commit(noResult: true);
  }

  // --- Banks ---

  Future<List<BankAccount>> getBanks() async {
    final db = await database;
    final rows = await db.query('banks', orderBy: 'sort_order ASC, id ASC');
    return rows.map(BankAccount.fromMap).toList();
  }

  Future<int> insertBank(BankAccount bank) async {
    final db = await database;
    return db.insert('banks', bank.toMap());
  }

  Future<void> updateBank(BankAccount bank) async {
    if (bank.id == null) return;
    final db = await database;
    await db.update(
      'banks',
      bank.toMap(),
      where: 'id = ?',
      whereArgs: [bank.id],
    );
  }

  Future<bool> isBankUsed(int bankId) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM transactions WHERE bank_id = ? OR to_bank_id = ?',
            [bankId, bankId],
          ),
        ) ??
        0;
    return count > 0;
  }

  Future<void> deleteBank(int bankId) async {
    final db = await database;
    await db.delete('banks', where: 'id = ?', whereArgs: [bankId]);
  }

  // --- Categories ---

  Future<List<CategoryItem>> getCategories() async {
    final db = await database;
    final rows = await db.query(
      'categories',
      orderBy: 'kind ASC, sort_order ASC, id ASC',
    );
    return rows.map(CategoryItem.fromMap).toList();
  }

  Future<int> insertCategory(CategoryItem category) async {
    final db = await database;
    return db.insert('categories', category.toMap());
  }

  Future<void> updateCategory(CategoryItem category) async {
    if (category.id == null) return;
    final db = await database;
    await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<bool> isCategoryUsed(int categoryId) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM transactions WHERE category_id = ?',
            [categoryId],
          ),
        ) ??
        0;
    return count > 0;
  }

  Future<void> deleteCategory(int categoryId) async {
    final db = await database;
    await db.delete('categories', where: 'id = ?', whereArgs: [categoryId]);
  }

  // --- Transactions ---

  Future<List<TransactionEntry>> getTransactions() async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      orderBy: 'date_iso DESC, id DESC',
    );
    return rows.map(TransactionEntry.fromMap).toList();
  }

  Future<int> insertTransaction(TransactionEntry entry) async {
    final db = await database;
    return db.insert('transactions', entry.toMap());
  }

  Future<void> updateTransaction(TransactionEntry entry) async {
    if (entry.id == null) return;
    final db = await database;
    await db.update(
      'transactions',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<void> deleteTransaction(int id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // --- Settings ---

  Future<double> getOverallMonthlyBudget() async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: ['overall_monthly_budget'],
    );
    if (rows.isEmpty) return 0;
    return double.tryParse(rows.first['value'] as String) ?? 0;
  }

  Future<void> setOverallMonthlyBudget(double amount) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': 'overall_monthly_budget', 'value': amount.toString()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<bool> getBoolSetting(String key, {bool defaultValue = false}) async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (rows.isEmpty) return defaultValue;
    return rows.first['value'] == 'true';
  }

  Future<void> setBoolSetting(String key, bool value) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': key, 'value': value ? 'true' : 'false'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --- Reset & Restore ---

  Future<void> resetAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('categories');
      await txn.delete('banks');
      await txn.insert(
        'app_settings',
        {'key': 'overall_monthly_budget', 'value': '0'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_settings',
        {'key': 'onboarding_completed', 'value': 'false'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> replaceAllData({
    required List<BankAccount> banks,
    required List<CategoryItem> categories,
    required List<TransactionEntry> transactions,
    required double overallMonthlyBudget,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('categories');
      await txn.delete('banks');

      for (final b in banks) {
        await txn.insert('banks', b.toMap());
      }
      for (final c in categories) {
        await txn.insert('categories', c.toMap());
      }
      for (final t in transactions) {
        await txn.insert('transactions', t.toMap());
      }
      await txn.insert(
        'app_settings',
        {
          'key': 'overall_monthly_budget',
          'value': overallMonthlyBudget.toString(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_settings',
        {'key': 'onboarding_completed', 'value': 'true'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
