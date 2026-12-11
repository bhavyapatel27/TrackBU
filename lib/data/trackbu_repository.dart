import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/bank_account.dart';
import '../models/category_item.dart';
import '../models/transaction_entry.dart';
import 'database_helper.dart';

class TrackBuDataSnapshot {
  final List<BankAccount> banks;
  final List<CategoryItem> categories;
  final List<TransactionEntry> transactions;
  final double overallMonthlyBudget;
  final bool onboardingCompleted;
  final bool hideBalances;
  final bool biometricLockEnabled;

  const TrackBuDataSnapshot({
    required this.banks,
    required this.categories,
    required this.transactions,
    required this.overallMonthlyBudget,
    required this.onboardingCompleted,
    required this.hideBalances,
    required this.biometricLockEnabled,
  });
}

/// Storage abstraction allowing either Supabase Postgres or local SQLite.
abstract class TrackBuRepository {
  bool get isCloudBacked;
  String? get currentUserEmail;

  Future<TrackBuDataSnapshot> loadAll();

  Future<int> saveBank(BankAccount bank);
  Future<String?> deleteBank(int bankId);

  Future<int> saveCategory(CategoryItem category);
  Future<String?> deleteCategory(int categoryId);

  Future<int> saveTransaction(TransactionEntry entry);
  Future<void> deleteTransaction(int id);

  Future<void> setOverallMonthlyBudget(double amount);
  Future<void> setOnboardingCompleted(bool completed);

  Future<void> setHideBalances(bool hidden);
  Future<void> setBiometricLockEnabled(bool enabled);

  Future<void> resetAllData();
  Future<void> replaceAllData({
    required List<BankAccount> banks,
    required List<CategoryItem> categories,
    required List<TransactionEntry> transactions,
    required double overallMonthlyBudget,
  });

  Future<bool> hasLocalDataToImport();
  Future<int> importLocalSqliteToCloud();
}

/// Local SQLite implementation (used for offline testing & local preferences).
class SqliteRepository implements TrackBuRepository {
  SqliteRepository({DatabaseHelper? dbHelper})
      : _db = dbHelper ?? DatabaseHelper();

  final DatabaseHelper _db;

  @override
  bool get isCloudBacked => false;

  @override
  String? get currentUserEmail => null;

  @override
  Future<TrackBuDataSnapshot> loadAll() async {
    return TrackBuDataSnapshot(
      banks: await _db.getBanks(),
      categories: await _db.getCategories(),
      transactions: await _db.getTransactions(),
      overallMonthlyBudget: await _db.getOverallMonthlyBudget(),
      onboardingCompleted: await _db.getBoolSetting('onboarding_completed'),
      hideBalances: await _db.getBoolSetting('hide_balances'),
      biometricLockEnabled: await _db.getBoolSetting('biometric_lock'),
    );
  }

  @override
  Future<int> saveBank(BankAccount bank) async {
    if (bank.id == null) {
      return _db.insertBank(bank);
    }
    await _db.updateBank(bank);
    return bank.id!;
  }

  @override
  Future<String?> deleteBank(int bankId) async {
    if (await _db.isBankUsed(bankId)) {
      return 'This bank has transactions. Edit it or delete those transactions first.';
    }
    await _db.deleteBank(bankId);
    return null;
  }

  @override
  Future<int> saveCategory(CategoryItem category) async {
    if (category.id == null) {
      return _db.insertCategory(category);
    }
    await _db.updateCategory(category);
    return category.id!;
  }

  @override
  Future<String?> deleteCategory(int categoryId) async {
    if (await _db.isCategoryUsed(categoryId)) {
      return 'This category has transactions. Rename it or delete those transactions first.';
    }
    await _db.deleteCategory(categoryId);
    return null;
  }

  @override
  Future<int> saveTransaction(TransactionEntry entry) async {
    if (entry.id == null) {
      return _db.insertTransaction(entry);
    }
    await _db.updateTransaction(entry);
    return entry.id!;
  }

  @override
  Future<void> deleteTransaction(int id) => _db.deleteTransaction(id);

  @override
  Future<void> setOverallMonthlyBudget(double amount) =>
      _db.setOverallMonthlyBudget(amount);

  @override
  Future<void> setOnboardingCompleted(bool completed) =>
      _db.setBoolSetting('onboarding_completed', completed);

  @override
  Future<void> setHideBalances(bool hidden) =>
      _db.setBoolSetting('hide_balances', hidden);

  @override
  Future<void> setBiometricLockEnabled(bool enabled) =>
      _db.setBoolSetting('biometric_lock', enabled);

  @override
  Future<void> resetAllData() => _db.resetAllData();

  @override
  Future<void> replaceAllData({
    required List<BankAccount> banks,
    required List<CategoryItem> categories,
    required List<TransactionEntry> transactions,
    required double overallMonthlyBudget,
  }) =>
      _db.replaceAllData(
        banks: banks,
        categories: categories,
        transactions: transactions,
        overallMonthlyBudget: overallMonthlyBudget,
      );

  @override
  Future<bool> hasLocalDataToImport() async => false;

  @override
  Future<int> importLocalSqliteToCloud() async => 0;
}

/// Supabase Postgres implementation with device-local lock/privacy preferences.
class SupabaseRepository implements TrackBuRepository {
  SupabaseRepository({
    required SupabaseClient client,
    DatabaseHelper? localDb,
  })  : _client = client,
        _localDb = localDb ?? DatabaseHelper();

  final SupabaseClient _client;
  final DatabaseHelper _localDb;

  @override
  bool get isCloudBacked => true;

  @override
  String? get currentUserEmail => _client.auth.currentUser?.email;

  String get _uid {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Not signed in to Supabase.');
    }
    return user.id;
  }

  Future<Map<String, dynamic>> _ensureProfile() async {
    final uid = _uid;
    final existing = await _client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();

    if (existing != null) return existing;

    final user = _client.auth.currentUser!;
    final inserted = await _client
        .from('profiles')
        .upsert({
          'id': uid,
          'email': user.email ?? '',
          'full_name': (user.userMetadata?['full_name'] as String?) ?? '',
        })
        .select()
        .single();
    return inserted;
  }

  @override
  Future<TrackBuDataSnapshot> loadAll() async {
    final uid = _uid;
    final profile = await _ensureProfile();

    final bankRows = await _client
        .from('banks')
        .select()
        .eq('user_id', uid)
        .order('sort_order', ascending: true)
        .order('id', ascending: true);

    final categoryRows = await _client
        .from('categories')
        .select()
        .eq('user_id', uid)
        .order('kind', ascending: true)
        .order('sort_order', ascending: true)
        .order('id', ascending: true);

    final txRows = await _client
        .from('transactions')
        .select()
        .eq('user_id', uid)
        .order('date_iso', ascending: false)
        .order('id', ascending: false);

    final hideBalances = await _localDb.getBoolSetting('hide_balances');
    final biometricLock = await _localDb.getBoolSetting('biometric_lock');

    return TrackBuDataSnapshot(
      banks: bankRows.map((r) => BankAccount.fromMap(r)).toList(),
      categories: categoryRows.map((r) => CategoryItem.fromMap(r)).toList(),
      transactions: txRows.map((r) => TransactionEntry.fromMap(r)).toList(),
      overallMonthlyBudget:
          ((profile['overall_monthly_budget'] as num?) ?? 0).toDouble(),
      onboardingCompleted: (profile['onboarding_completed'] as bool?) ?? false,
      hideBalances: hideBalances,
      biometricLockEnabled: biometricLock,
    );
  }

  @override
  Future<int> saveBank(BankAccount bank) async {
    final uid = _uid;
    final payload = {
      'user_id': uid,
      'name': bank.name,
      'opening_balance': bank.openingBalance,
      'color_value': bank.colorValue,
      'account_hint': bank.accountHint,
      'sort_order': bank.sortOrder,
    };

    if (bank.id == null) {
      final row =
          await _client.from('banks').insert(payload).select('id').single();
      return row['id'] as int;
    }

    await _client
        .from('banks')
        .update(payload)
        .eq('id', bank.id!)
        .eq('user_id', uid);
    return bank.id!;
  }

  @override
  Future<String?> deleteBank(int bankId) async {
    final uid = _uid;
    final used = await _client
        .from('transactions')
        .select('id')
        .eq('user_id', uid)
        .or('bank_id.eq.$bankId,to_bank_id.eq.$bankId')
        .limit(1);

    if (used.isNotEmpty) {
      return 'This bank has transactions. Edit it or delete those transactions first.';
    }

    await _client.from('banks').delete().eq('id', bankId).eq('user_id', uid);
    return null;
  }

  @override
  Future<int> saveCategory(CategoryItem category) async {
    final uid = _uid;
    final payload = {
      'user_id': uid,
      'name': category.name,
      'kind': category.kind.dbValue,
      'color_value': category.colorValue,
      'icon_code_point': category.iconCodePoint,
      'monthly_budget': category.monthlyBudget,
      'sort_order': category.sortOrder,
    };

    if (category.id == null) {
      final row = await _client
          .from('categories')
          .insert(payload)
          .select('id')
          .single();
      return row['id'] as int;
    }

    await _client
        .from('categories')
        .update(payload)
        .eq('id', category.id!)
        .eq('user_id', uid);
    return category.id!;
  }

  @override
  Future<String?> deleteCategory(int categoryId) async {
    final uid = _uid;
    final used = await _client
        .from('transactions')
        .select('id')
        .eq('user_id', uid)
        .eq('category_id', categoryId)
        .limit(1);

    if (used.isNotEmpty) {
      return 'This category has transactions. Rename it or delete those transactions first.';
    }

    await _client
        .from('categories')
        .delete()
        .eq('id', categoryId)
        .eq('user_id', uid);
    return null;
  }

  @override
  Future<int> saveTransaction(TransactionEntry entry) async {
    final uid = _uid;
    final payload = {
      'user_id': uid,
      'type': entry.type.dbValue,
      'amount': entry.amount,
      'bank_id': entry.bankId,
      'to_bank_id': entry.toBankId,
      'category_id': entry.categoryId,
      'date_iso': entry.date.toUtc().toIso8601String(),
      'note': entry.note,
    };

    if (entry.id == null) {
      final row = await _client
          .from('transactions')
          .insert(payload)
          .select('id')
          .single();
      return row['id'] as int;
    }

    await _client
        .from('transactions')
        .update(payload)
        .eq('id', entry.id!)
        .eq('user_id', uid);
    return entry.id!;
  }

  @override
  Future<void> deleteTransaction(int id) async {
    await _client
        .from('transactions')
        .delete()
        .eq('id', id)
        .eq('user_id', _uid);
  }

  @override
  Future<void> setOverallMonthlyBudget(double amount) async {
    await _client.from('profiles').update({
      'overall_monthly_budget': amount,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', _uid);
  }

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    await _client.from('profiles').update({
      'onboarding_completed': completed,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', _uid);
  }

  @override
  Future<void> setHideBalances(bool hidden) =>
      _localDb.setBoolSetting('hide_balances', hidden);

  @override
  Future<void> setBiometricLockEnabled(bool enabled) =>
      _localDb.setBoolSetting('biometric_lock', enabled);

  @override
  Future<void> resetAllData() async {
    final uid = _uid;
    await _client.from('transactions').delete().eq('user_id', uid);
    await _client.from('categories').delete().eq('user_id', uid);
    await _client.from('banks').delete().eq('user_id', uid);
    await _client.from('profiles').update({
      'overall_monthly_budget': 0,
      'onboarding_completed': false,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', uid);
  }

  @override
  Future<void> replaceAllData({
    required List<BankAccount> banks,
    required List<CategoryItem> categories,
    required List<TransactionEntry> transactions,
    required double overallMonthlyBudget,
  }) async {
    await resetAllData();
    final bankIdMap = <int, int>{};
    final catIdMap = <int, int>{};

    for (final b in banks) {
      final newId = await saveBank(
        BankAccount(
          name: b.name,
          openingBalance: b.openingBalance,
          colorValue: b.colorValue,
          accountHint: b.accountHint,
          sortOrder: b.sortOrder,
        ),
      );
      if (b.id != null) {
        bankIdMap[b.id!] = newId;
      }
    }

    for (final c in categories) {
      final newId = await saveCategory(
        CategoryItem(
          name: c.name,
          kind: c.kind,
          colorValue: c.colorValue,
          iconCodePoint: c.iconCodePoint,
          monthlyBudget: c.monthlyBudget,
          sortOrder: c.sortOrder,
        ),
      );
      if (c.id != null) {
        catIdMap[c.id!] = newId;
      }
    }

    for (final tx in transactions) {
      final mappedBank = bankIdMap[tx.bankId];
      if (mappedBank == null) continue;
      final mappedToBank =
          tx.toBankId != null ? bankIdMap[tx.toBankId!] : null;
      final mappedCat =
          tx.categoryId != null ? catIdMap[tx.categoryId!] : null;

      await saveTransaction(
        TransactionEntry(
          type: tx.type,
          amount: tx.amount,
          bankId: mappedBank,
          toBankId: mappedToBank,
          categoryId: mappedCat,
          date: tx.date,
          note: tx.note,
          createdAt: tx.createdAt,
        ),
      );
    }

    await setOverallMonthlyBudget(overallMonthlyBudget);
    await setOnboardingCompleted(true);
  }

  @override
  Future<bool> hasLocalDataToImport() async {
    final localBanks = await _localDb.getBanks();
    return localBanks.isNotEmpty;
  }

  @override
  Future<int> importLocalSqliteToCloud() async {
    final localBanks = await _localDb.getBanks();
    if (localBanks.isEmpty) return 0;

    final localCats = await _localDb.getCategories();
    final localTxs = await _localDb.getTransactions();
    final localBudget = await _localDb.getOverallMonthlyBudget();

    await replaceAllData(
      banks: localBanks,
      categories: localCats,
      transactions: localTxs,
      overallMonthlyBudget: localBudget,
    );
    return localTxs.length;
  }
}
