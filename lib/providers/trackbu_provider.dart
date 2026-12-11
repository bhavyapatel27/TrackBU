import 'package:flutter/foundation.dart';

import '../data/trackbu_repository.dart';
import '../models/bank_account.dart';
import '../models/category_item.dart';
import '../models/transaction_entry.dart';
import '../services/export_service.dart';
import '../services/finance_calculator.dart';
import '../theme/app_theme.dart';

/// Central state container for TrackBU (backed by Supabase or local SQLite).
class TrackBuProvider extends ChangeNotifier {
  TrackBuProvider({TrackBuRepository? repository})
      : _repo = repository ?? SqliteRepository();

  TrackBuRepository _repo;

  bool _isLoading = true;
  bool _isSyncing = false;
  String? _lastError;
  bool _onboardingCompleted = false;
  bool _hideBalances = false;
  bool _biometricLockEnabled = false;
  bool _hasLocalDataToImport = false;

  List<BankAccount> _banks = [];
  List<CategoryItem> _categories = [];
  List<TransactionEntry> _transactions = [];
  double _overallMonthlyBudget = 0;
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get lastError => _lastError;
  bool get isCloudBacked => _repo.isCloudBacked;
  String? get currentUserEmail => _repo.currentUserEmail;
  bool get onboardingCompleted => _onboardingCompleted;
  bool get hideBalances => _hideBalances;
  bool get biometricLockEnabled => _biometricLockEnabled;
  bool get hasLocalDataToImport => _hasLocalDataToImport;

  List<BankAccount> get banks => List.unmodifiable(_banks);
  List<CategoryItem> get categories => List.unmodifiable(_categories);
  List<TransactionEntry> get transactions => List.unmodifiable(_transactions);
  double get overallMonthlyBudget => _overallMonthlyBudget;
  DateTime get selectedMonth => _selectedMonth;

  /// Formats an amount or returns masked text when privacy mode is active.
  String displayAmount(double amount, {bool showSign = false}) {
    if (_hideBalances) return '₹ ••••';
    return AppTheme.formatInr(amount, showSign: showSign);
  }

  void attachRepository(TrackBuRepository repository) {
    _repo = repository;
  }

  Future<void> initialize() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      await _reloadAll();
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshData() async {
    _isSyncing = true;
    _lastError = null;
    notifyListeners();
    try {
      await _reloadAll();
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  void clearInMemoryState() {
    _banks = [];
    _categories = [];
    _transactions = [];
    _overallMonthlyBudget = 0;
    _onboardingCompleted = false;
    _hasLocalDataToImport = false;
    _lastError = null;
    notifyListeners();
  }

  Future<void> _reloadAll() async {
    final snapshot = await _repo.loadAll();
    _banks = snapshot.banks;
    _categories = snapshot.categories;
    _transactions = snapshot.transactions;
    _overallMonthlyBudget = snapshot.overallMonthlyBudget;
    _onboardingCompleted = snapshot.onboardingCompleted;
    _hideBalances = snapshot.hideBalances;
    _biometricLockEnabled = snapshot.biometricLockEnabled;
    _hasLocalDataToImport = await _repo.hasLocalDataToImport();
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

  Future<void> completeOnboarding() async {
    await _repo.setOnboardingCompleted(true);
    _onboardingCompleted = true;
    notifyListeners();
  }

  Future<void> toggleHideBalances() async {
    _hideBalances = !_hideBalances;
    await _repo.setHideBalances(_hideBalances);
    notifyListeners();
  }

  Future<void> setBiometricLockEnabled(bool enabled) async {
    _biometricLockEnabled = enabled;
    await _repo.setBiometricLockEnabled(enabled);
    notifyListeners();
  }

  Future<void> resetToOnboarding() async {
    await _repo.resetAllData();
    await _reloadAll();
    notifyListeners();
  }

  Future<int> importLocalDataToCloud() async {
    final count = await _repo.importLocalSqliteToCloud();
    await _reloadAll();
    notifyListeners();
    return count;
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

  double get sumOfExpenseCategoryBudgets {
    return _categories
        .where((c) => c.kind == CategoryKind.expense && c.monthlyBudget > 0)
        .fold(0.0, (sum, c) => sum + c.monthlyBudget);
  }

  double get effectiveMonthlyBudget => _overallMonthlyBudget > 0
      ? _overallMonthlyBudget
      : sumOfExpenseCategoryBudgets;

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

  Future<int> addTransaction(TransactionEntry entry) async {
    final id = await _repo.saveTransaction(entry);
    await _reloadAll();
    notifyListeners();
    return id;
  }

  Future<void> updateTransaction(TransactionEntry entry) async {
    await _repo.saveTransaction(entry);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> deleteTransaction(int id) async {
    await _repo.deleteTransaction(id);
    await _reloadAll();
    notifyListeners();
  }

  // --- Bank CRUD ---

  Future<int> saveBank(BankAccount bank) async {
    final toSave = bank.id == null
        ? bank.copyWith(sortOrder: _banks.length)
        : bank;
    final id = await _repo.saveBank(toSave);
    await _reloadAll();
    notifyListeners();
    return id;
  }

  Future<String?> deleteBank(int bankId) async {
    if (_banks.length <= 1) {
      return 'Keep at least one bank account.';
    }
    final err = await _repo.deleteBank(bankId);
    if (err != null) return err;
    await _reloadAll();
    notifyListeners();
    return null;
  }

  // --- Category & Budget CRUD ---

  Future<int> saveCategory(CategoryItem category) async {
    final toSave = category.id == null
        ? category.copyWith(sortOrder: _categories.length)
        : category;
    final id = await _repo.saveCategory(toSave);
    await _reloadAll();
    notifyListeners();
    return id;
  }

  Future<String?> deleteCategory(int categoryId) async {
    final err = await _repo.deleteCategory(categoryId);
    if (err != null) return err;
    await _reloadAll();
    notifyListeners();
    return null;
  }

  Future<void> setOverallMonthlyBudget(double amount) async {
    await _repo.setOverallMonthlyBudget(amount);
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
    await _repo.replaceAllData(
      banks: parsed.banks,
      categories: parsed.categories,
      transactions: parsed.transactions,
      overallMonthlyBudget: parsed.overallMonthlyBudget,
    );
    await _reloadAll();
    notifyListeners();
  }
}
