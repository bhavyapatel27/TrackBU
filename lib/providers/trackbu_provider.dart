import 'package:flutter/foundation.dart';

import '../data/database_helper.dart';
import '../models/bank_account.dart';
import '../models/category_item.dart';
import '../models/transaction_entry.dart';
import '../services/export_service.dart';
import '../services/finance_calculator.dart';

/// Central state container for TrackBU.
class TrackBuProvider extends ChangeNotifier {
  TrackBuProvider({DatabaseHelper? dbHelper})
      : _db = dbHelper ?? DatabaseHelper();

  final DatabaseHelper _db;

  bool _isLoading = true;
  List<BankAccount> _banks = [];
  List<CategoryItem> _categories = [];
  List<TransactionEntry> _transactions = [];
  double _overallMonthlyBudget = 0;
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  bool get isLoading => _isLoading;
  List<BankAccount> get banks => List.unmodifiable(_banks);
  List<CategoryItem> get categories => List.unmodifiable(_categories);
  List<TransactionEntry> get transactions => List.unmodifiable(_transactions);
  double get overallMonthlyBudget => _overallMonthlyBudget;
  DateTime get selectedMonth => _selectedMonth;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    await _reloadAll();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _reloadAll() async {
    _banks = await _db.getBanks();
    _categories = await _db.getCategories();
    _transactions = await _db.getTransactions();
    _overallMonthlyBudget = await _db.getOverallMonthlyBudget();
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month);
    notifyListeners();
  }

  void previousMonth() {
    setSelectedMonth(DateTime(_selectedMonth.year, _selectedMonth.month - 1));
  }

  void nextMonth() {
    setSelectedMonth(DateTime(_selectedMonth.year, _selectedMonth.month + 1));
  }

  // --- Computed views ---

  Map<int, double> get bankBalances => FinanceCalculator.calculateBankBalances(
        banks: _banks,
        transactions: _transactions,
      );

  double get totalNetWorth =>
      bankBalances.values.fold(0.0, (sum, bal) => sum + bal);

  MonthlySummary get currentMonthSummary =>
      FinanceCalculator.calculateMonthlySummary(
        transactions: _transactions,
        month: _selectedMonth,
      );

  List<TransactionEntry> get currentMonthTransactions =>
      FinanceCalculator.transactionsForMonth(_transactions, _selectedMonth);

  List<CategorySpendSummary> expenseBreakdown({bool includeZeroSpend = false}) {
    return FinanceCalculator.categoryBreakdownForMonth(
      categories: _categories,
      transactions: _transactions,
      month: _selectedMonth,
      kind: CategoryKind.expense,
      includeZeroSpend: includeZeroSpend,
    );
  }

  List<CategorySpendSummary> investmentBreakdown({
    bool includeZeroSpend = false,
  }) {
    return FinanceCalculator.categoryBreakdownForMonth(
      categories: _categories,
      transactions: _transactions,
      month: _selectedMonth,
      kind: CategoryKind.investment,
      includeZeroSpend: includeZeroSpend,
    );
  }

  BankAccount? bankById(int? id) {
    if (id == null) return null;
    for (final b in _banks) {
      if (b.id == id) return b;
    }
    return null;
  }

  CategoryItem? categoryById(int? id) {
    if (id == null) return null;
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<CategoryItem> categoriesForTransactionType(TransactionType type) {
    switch (type) {
      case TransactionType.income:
        return _categories
            .where((c) => c.kind == CategoryKind.income)
            .toList();
      case TransactionType.expense:
        return _categories
            .where((c) => c.kind == CategoryKind.expense)
            .toList();
      case TransactionType.investment:
        return _categories
            .where((c) => c.kind == CategoryKind.investment)
            .toList();
      case TransactionType.transfer:
        return const [];
    }
  }

  // --- Transaction CRUD ---

  Future<void> addTransaction(TransactionEntry entry) async {
    await _db.insertTransaction(entry);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> updateTransaction(TransactionEntry entry) async {
    await _db.updateTransaction(entry);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> deleteTransaction(int id) async {
    await _db.deleteTransaction(id);
    await _reloadAll();
    notifyListeners();
  }

  // --- Bank CRUD ---

  Future<void> saveBank(BankAccount bank) async {
    if (bank.id == null) {
      await _db.insertBank(bank.copyWith(sortOrder: _banks.length));
    } else {
      await _db.updateBank(bank);
    }
    await _reloadAll();
    notifyListeners();
  }

  Future<String?> deleteBank(int bankId) async {
    if (_banks.length <= 1) {
      return 'Keep at least one bank account.';
    }
    if (await _db.isBankUsed(bankId)) {
      return 'This bank has transactions. Edit it or delete those transactions first.';
    }
    await _db.deleteBank(bankId);
    await _reloadAll();
    notifyListeners();
    return null;
  }

  // --- Category & Budget CRUD ---

  Future<void> saveCategory(CategoryItem category) async {
    if (category.id == null) {
      await _db.insertCategory(category.copyWith(sortOrder: _categories.length));
    } else {
      await _db.updateCategory(category);
    }
    await _reloadAll();
    notifyListeners();
  }

  Future<String?> deleteCategory(int categoryId) async {
    if (await _db.isCategoryUsed(categoryId)) {
      return 'This category has transactions. Rename it or delete those transactions first.';
    }
    await _db.deleteCategory(categoryId);
    await _reloadAll();
    notifyListeners();
    return null;
  }

  Future<void> setOverallMonthlyBudget(double amount) async {
    await _db.setOverallMonthlyBudget(amount);
    _overallMonthlyBudget = amount;
    notifyListeners();
  }

  // --- Export & Restore ---

  String generateCsv() {
    return ExportService.buildCsv(
      transactions: _transactions,
      banks: _banks,
      categories: _categories,
    );
  }

  String generateJsonBackup() {
    return ExportService.buildJsonBackup(
      banks: _banks,
      categories: _categories,
      transactions: _transactions,
      overallMonthlyBudget: _overallMonthlyBudget,
    );
  }

  Future<void> restoreFromJson(String jsonText) async {
    final parsed = ExportService.parseJsonBackup(jsonText);
    await _db.replaceAllData(
      banks: parsed.banks,
      categories: parsed.categories,
      transactions: parsed.transactions,
      overallMonthlyBudget: parsed.overallMonthlyBudget,
    );
    await _reloadAll();
    notifyListeners();
  }
}
