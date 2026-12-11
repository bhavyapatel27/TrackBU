import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/bank_account.dart';
import '../models/category_item.dart';
import '../models/transaction_entry.dart';
import '../providers/trackbu_provider.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

/// Guided 3-step first-time setup: Bank 1 -> Category & Budget -> Income.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  bool _busy = false;

  // Step 1: First Bank
  final _bankNameCtrl = TextEditingController();
  final _bankBalCtrl = TextEditingController(text: '0');
  int _bankColor = AppTheme.paletteColors.first;
  int? _firstBankId;

  // Step 2: Categories & Budgets
  final _catNameCtrl = TextEditingController();
  final _catBudgetCtrl = TextEditingController();
  CategoryKind _catKind = CategoryKind.expense;
  int _catIcon = 3;
  int _catColor = AppTheme.paletteColors[5];

  // Step 3: Income Category & First Income
  final _incCatCtrl = TextEditingController(text: 'Salary');
  final _incAmountCtrl = TextEditingController();

  static const _expenseSuggestions = <(String, int, int)>[
    ('Food & Drinks', 3, 0xFFEA580C),
    ('Travel & Petrol', 4, 0xFF2563EB),
    ('Hostel & Rent', 5, 0xFF4F46E5),
    ('Sent Home', 6, 0xFF7C3AED),
    ('Shopping', 7, 0xFFDB2777),
  ];

  static const _investmentSuggestions = <(String, int, int)>[
    ('Mutual Funds', 9, 0xFF0284C7),
    ('Stocks', 10, 0xFF0F766E),
    ('Savings / FD', 11, 0xFF16A34A),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<TrackBuProvider>();
      if (provider.banks.isNotEmpty) {
        final b = provider.banks.first;
        setState(() {
          _firstBankId = b.id;
          _bankNameCtrl.text = b.name;
          _bankBalCtrl.text = b.openingBalance.toStringAsFixed(0);
          _bankColor = b.colorValue;
        });
      }
    });
  }

  @override
  void dispose() {
    _bankNameCtrl.dispose();
    _bankBalCtrl.dispose();
    _catNameCtrl.dispose();
    _catBudgetCtrl.dispose();
    _incCatCtrl.dispose();
    _incAmountCtrl.dispose();
    super.dispose();
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _saveStep1Bank(TrackBuProvider provider) async {
    final name = _bankNameCtrl.text.trim();
    if (name.isEmpty) {
      _showMsg('Please enter your first bank name.');
      return;
    }
    setState(() => _busy = true);
    final bal = double.tryParse(_bankBalCtrl.text.trim()) ?? 0;
    final id = await provider.saveBank(
      BankAccount(
        id: _firstBankId,
        name: name,
        openingBalance: bal,
        colorValue: _bankColor,
      ),
    );
    if (!mounted) return;
    setState(() {
      _firstBankId = id;
      _busy = false;
      _step = 1;
    });
  }

  Future<bool> _addCurrentCategory(TrackBuProvider provider) async {
    final name = _catNameCtrl.text.trim();
    if (name.isEmpty) return false;

    final budget = double.tryParse(_catBudgetCtrl.text.trim()) ?? 0;
    await provider.saveCategory(
      CategoryItem(
        name: name,
        kind: _catKind,
        colorValue: _catColor,
        iconCodePoint: _catIcon,
        monthlyBudget: budget,
      ),
    );
    _catNameCtrl.clear();
    _catBudgetCtrl.clear();
    return true;
  }

  Future<void> _goToStep3(TrackBuProvider provider) async {
    setState(() => _busy = true);
    if (_catNameCtrl.text.trim().isNotEmpty) {
      await _addCurrentCategory(provider);
    }
    final added = provider.categories
        .where((c) => c.kind != CategoryKind.income)
        .toList();
    if (!mounted) return;
    setState(() => _busy = false);

    if (added.isEmpty) {
      _showMsg('Add at least one category (like Food & Drinks) to continue.');
      return;
    }
    setState(() => _step = 2);
  }

  Future<void> _finishSetup(TrackBuProvider provider) async {
    final incName = _incCatCtrl.text.trim();
    if (incName.isEmpty) {
      _showMsg('Please enter an income category (like Salary).');
      return;
    }
    setState(() => _busy = true);

    // Avoid duplicating an income category if user goes back/forth
    final existingInc = provider.categories.where(
      (c) =>
          c.kind == CategoryKind.income &&
          c.name.toLowerCase() == incName.toLowerCase(),
    );

    final int incCatId;
    if (existingInc.isNotEmpty) {
      incCatId = existingInc.first.id!;
    } else {
      incCatId = await provider.saveCategory(
        CategoryItem(
          name: incName,
          kind: CategoryKind.income,
          colorValue: 0xFF16A34A,
          iconCodePoint: 1,
        ),
      );
    }

    final amount = double.tryParse(_incAmountCtrl.text.trim()) ?? 0;
    final targetBankId = _firstBankId ??
        (provider.banks.isNotEmpty ? provider.banks.first.id : null);

    if (amount > 0 && targetBankId != null) {
      final now = DateTime.now();
      await provider.addTransaction(
        TransactionEntry(
          type: TransactionType.income,
          amount: amount,
          bankId: targetBankId,
          categoryId: incCatId,
          date: now,
          note: 'Initial $incName',
          createdAt: now,
        ),
      );
    }

    await provider.completeOnboarding();
    if (!mounted) return;
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackBuProvider>();
    final addedCategories = provider.categories
        .where((c) => c.kind != CategoryKind.income)
        .toList();

    return Scaffold(
      backgroundColor: AppTheme.surfaceBg,
      body: SafeArea(
        child: Column(
          children: [
            // Clean Header & Step Indicator
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppTheme.brandPrimary,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Welcome to TrackBU',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Step ${_step + 1} of 3',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.brandPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (_step + 1) / 3,
                      minHeight: 6,
                      backgroundColor: const Color(0xFFE2E8F0),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (_step == 0) _buildStep1Bank(),
                  if (_step == 1) _buildStep2Categories(provider, addedCategories),
                  if (_step == 2) _buildStep3Income(provider),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _importLocal(TrackBuProvider provider) async {
    setState(() => _busy = true);
    try {
      final count = await provider.importLocalDataToCloud();
      if (!mounted) return;
      _showMsg('Imported $count transactions to your cloud account!');
    } catch (e) {
      if (mounted) _showMsg('Import failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _buildStep1Bank() {
    final provider = context.watch<TrackBuProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (provider.hasLocalDataToImport) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.brandPrimary),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Existing Phone Data Found',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.brandPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Want to upload your previous TrackBU banks, categories, and transactions directly to Supabase?',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _importLocal(provider),
                  icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                  label: const Text('Import Local Data to Cloud'),
                ),
              ],
            ),
          ),
        ],
        const Text(
          'Add your first bank account',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Start with one main bank account. You can add Bank 2, 3, or 4 anytime later in Manage.',
          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['HDFC', 'SBI', 'ICICI', 'Kotak', 'Axis'].map((bank) {
            return ActionChip(
              label: Text(bank),
              onPressed: () => _bankNameCtrl.text = bank,
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _bankNameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Bank Name',
            hintText: 'e.g., HDFC Salary, SBI UPI',
            prefixIcon: Icon(Icons.account_balance_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _bankBalCtrl,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d{0,2}')),
          ],
          decoration: const InputDecoration(
            labelText: 'Current / Opening Balance (Optional)',
            prefixText: '₹ ',
            hintText: '0',
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Pick a color tag',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: AppTheme.paletteColors.take(6).map((c) {
            return GestureDetector(
              onTap: () => setState(() => _bankColor = c),
              child: CircleAvatar(
                radius: 15,
                backgroundColor: Color(c),
                child: _bankColor == c
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : null,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            onPressed:
                _busy ? null : () => _saveStep1Bank(context.read<TrackBuProvider>()),
            child: const Text(
              'Save Bank & Continue',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2Categories(
    TrackBuProvider provider,
    List<CategoryItem> addedCategories,
  ) {
    final suggestions = _catKind == CategoryKind.expense
        ? _expenseSuggestions
        : _investmentSuggestions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Create category & monthly budget',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Add your first spending or investment category and set its monthly limit. You can add a 2nd or 3rd category right here or later.',
          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 16),

        if (addedCategories.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Added (${addedCategories.length})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.brandPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ...addedCategories.map((c) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          AppIcons.resolve(c.iconCodePoint),
                          size: 18,
                          color: Color(c.colorValue),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${c.name} (${c.kind.label})',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          c.monthlyBudget > 0
                              ? AppTheme.formatInr(c.monthlyBudget)
                              : 'No limit',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Add Category Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Expense'),
                    selected: _catKind == CategoryKind.expense,
                    onSelected: (_) => setState(() {
                      _catKind = CategoryKind.expense;
                      _catIcon = 3;
                      _catColor = 0xFFEA580C;
                    }),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Investment'),
                    selected: _catKind == CategoryKind.investment,
                    onSelected: (_) => setState(() {
                      _catKind = CategoryKind.investment;
                      _catIcon = 9;
                      _catColor = 0xFF0284C7;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: suggestions.map((s) {
                  return ActionChip(
                    label: Text(s.$1),
                    onPressed: () {
                      setState(() {
                        _catNameCtrl.text = s.$1;
                        _catIcon = s.$2;
                        _catColor = s.$3;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _catNameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Category Name',
                  hintText: 'e.g., Food & Drinks, Travel',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _catBudgetCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText: _catKind == CategoryKind.investment
                      ? 'Monthly Investment Goal (₹)'
                      : 'Monthly Budget for this Category (₹)',
                  prefixText: '₹ ',
                  hintText: 'e.g., 6000',
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () async {
                          final ok = await _addCurrentCategory(provider);
                          if (!ok && mounted) {
                            _showMsg('Enter a category name first.');
                          }
                        },
                  icon: const Icon(Icons.add),
                  label: Text(
                    addedCategories.isEmpty
                        ? 'Add Category'
                        : 'Add Another Category',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            TextButton(
              onPressed: () => setState(() => _step = 0),
              child: const Text('Back'),
            ),
            const Spacer(),
            FilledButton(
              onPressed: _busy ? null : () => _goToStep3(provider),
              child: const Text('Continue to Income →'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep3Income(TrackBuProvider provider) {
    final bankName = provider.banks.isNotEmpty
        ? provider.banks.first.name
        : 'your bank';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Add your income & start tracking',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Name your income category (like Salary) and optionally log this month\'s income into $bankName.',
          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: ['Salary', 'Allowance', 'Freelance', 'Bonus'].map((inc) {
            return ActionChip(
              label: Text(inc),
              onPressed: () => _incCatCtrl.text = inc,
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _incCatCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Income Category Name',
            prefixIcon: Icon(Icons.payments_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _incAmountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          decoration: InputDecoration(
            labelText: 'This Month\'s Income Amount (Optional)',
            prefixText: '₹ ',
            hintText: 'e.g., 50000 (leave blank to add later)',
            helperText: 'Will be added to $bankName',
          ),
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            TextButton(
              onPressed: () => setState(() => _step = 1),
              child: const Text('Back'),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: _busy ? null : () => _finishSetup(provider),
              icon: const Icon(Icons.check_rounded),
              label: const Text('Start Tracking'),
            ),
          ],
        ),
      ],
    );
  }
}
