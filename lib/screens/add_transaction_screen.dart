import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/category_item.dart';
import '../models/transaction_entry.dart';
import '../providers/trackbu_provider.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

/// Fast 5-second form for adding or editing any transaction.
class AddTransactionScreen extends StatefulWidget {
  final TransactionEntry? existing;
  final int? preselectedBankId;

  const AddTransactionScreen({
    super.key,
    this.existing,
    this.preselectedBankId,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _type;
  int? _bankId;
  int? _toBankId;
  int? _categoryId;
  late DateTime _date;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _type = ex?.type ?? TransactionType.expense;
    _amountController = TextEditingController(
      text: ex != null ? _formatEditableAmount(ex.amount) : '',
    );
    _noteController = TextEditingController(text: ex?.note ?? '');
    _bankId = ex?.bankId ?? widget.preselectedBankId;
    _toBankId = ex?.toBankId;
    _categoryId = ex?.categoryId;
    _date = ex?.date ?? DateTime.now();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<TrackBuProvider>();
      setState(() {
        _bankId ??=
            provider.banks.isNotEmpty ? provider.banks.first.id : null;
        if (_type == TransactionType.transfer) {
          _toBankId ??= _pickDifferentBank(provider, _bankId);
        } else {
          final cats = provider.categoriesForTransactionType(_type);
          if (_categoryId == null ||
              !cats.any((c) => c.id == _categoryId)) {
            _categoryId = cats.isNotEmpty ? cats.first.id : null;
          }
        }
      });
    });
  }

  String _formatEditableAmount(double value) {
    if ((value - value.roundToDouble()).abs() < 0.005) {
      return value.round().toString();
    }
    return value.toStringAsFixed(2);
  }

  int? _pickDifferentBank(TrackBuProvider provider, int? fromBankId) {
    for (final b in provider.banks) {
      if (b.id != null && b.id != fromBankId) {
        return b.id;
      }
    }
    return null;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onTypeChanged(TransactionType newType, TrackBuProvider provider) {
    setState(() {
      _type = newType;
      if (newType == TransactionType.transfer) {
        _categoryId = null;
        if (_toBankId == null || _toBankId == _bankId) {
          _toBankId = _pickDifferentBank(provider, _bankId);
        }
      } else {
        _toBankId = null;
        final cats = provider.categoriesForTransactionType(newType);
        _categoryId = cats.isNotEmpty ? cats.first.id : null;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<TrackBuProvider>();
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;

    if (_bankId == null) {
      _showMsg('Please select a bank account.');
      return;
    }
    if (_type == TransactionType.transfer) {
      if (_toBankId == null) {
        _showMsg('Add a second bank account to record a self-transfer.');
        return;
      }
      if (_toBankId == _bankId) {
        _showMsg('Source and destination banks must be different.');
        return;
      }
    } else if (_categoryId == null) {
      _showMsg('Please select a category.');
      return;
    }

    setState(() => _saving = true);
    final entry = TransactionEntry(
      id: widget.existing?.id,
      type: _type,
      amount: amount,
      bankId: _bankId!,
      toBankId: _type == TransactionType.transfer ? _toBankId : null,
      categoryId: _type == TransactionType.transfer ? null : _categoryId,
      date: _date,
      note: _noteController.text.trim(),
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );

    if (_isEditing) {
      await provider.updateTransaction(entry);
    } else {
      await provider.addTransaction(entry);
    }

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    final id = widget.existing?.id;
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: const Text(
          'This will remove the entry and recalculate your bank balance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.expenseColor,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<TrackBuProvider>().deleteTransaction(id);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _quickCreateCategory(TrackBuProvider provider) async {
    final kind = switch (_type) {
      TransactionType.income => CategoryKind.income,
      TransactionType.investment => CategoryKind.investment,
      _ => CategoryKind.expense,
    };
    final nameCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('New ${kind.label} Category'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Category Name',
                hintText: 'e.g., Food, Travel, Salary',
              ),
            ),
            if (kind != CategoryKind.income) ...[
              const SizedBox(height: 12),
              TextField(
                controller: budgetCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monthly Budget (Optional)',
                  prefixText: '₹ ',
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (created == true) {
      final budget = double.tryParse(budgetCtrl.text.trim()) ?? 0;
      final newId = await provider.saveCategory(
        CategoryItem(
          name: nameCtrl.text.trim(),
          kind: kind,
          colorValue: switch (_type) {
            TransactionType.income => 0xFF16A34A,
            TransactionType.investment => 0xFF0284C7,
            _ => 0xFFEA580C,
          },
          iconCodePoint: kind == CategoryKind.income
              ? 1
              : (kind == CategoryKind.investment ? 9 : 3),
          monthlyBudget: kind == CategoryKind.income ? 0 : budget,
        ),
      );
      if (mounted) {
        setState(() => _categoryId = newId);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackBuProvider>();
    final banks = provider.banks;
    final availableTypes = banks.length >= 2
        ? TransactionType.values
        : TransactionType.values
            .where((t) => t != TransactionType.transfer)
            .toList();
    final categories = provider.categoriesForTransactionType(_type);
    final activeColor = AppTheme.colorForType(_type);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Transaction' : 'Add Transaction'),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppTheme.expenseColor),
              tooltip: 'Delete transaction',
              onPressed: _delete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Transaction Type Selector
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: availableTypes.map((t) {
                  final selected = _type == t;
                  final tColor = AppTheme.colorForType(t);
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(t.label),
                      selected: selected,
                      selectedColor: tColor.withAlpha(40),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: selected ? tColor : const Color(0xFF475569),
                      ),
                      side: BorderSide(
                        color: selected ? tColor : const Color(0xFFCBD5E1),
                      ),
                      onSelected: (_) => _onTypeChanged(t, provider),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Amount Input
            TextFormField(
              controller: _amountController,
              autofocus: !_isEditing,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: activeColor,
              ),
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: '₹ ',
                prefixStyle: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: activeColor,
                ),
                hintText: '0',
              ),
              validator: (val) {
                final parsed = double.tryParse((val ?? '').trim());
                if (parsed == null || parsed <= 0) {
                  return 'Enter a valid amount greater than 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),

            // Quick amount chips for daily entries (like ₹200 food)
            Wrap(
              spacing: 8,
              children: [100, 200, 500, 1000, 5000].map((preset) {
                return ActionChip(
                  label: Text('₹$preset'),
                  onPressed: () {
                    _amountController.text = preset.toString();
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 18),

            // Bank Account Selector
            Text(
              _type == TransactionType.transfer
                  ? 'From Bank Account'
                  : 'Bank Account',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: banks.map((bank) {
                final selected = _bankId == bank.id;
                final bColor = Color(bank.colorValue);
                return ChoiceChip(
                  avatar: CircleAvatar(
                    backgroundColor: bColor,
                    radius: 6,
                  ),
                  label: Text(bank.name),
                  selected: selected,
                  selectedColor: bColor.withAlpha(35),
                  onSelected: (_) {
                    setState(() {
                      _bankId = bank.id;
                      if (_type == TransactionType.transfer &&
                          _toBankId == _bankId) {
                        _toBankId = _pickDifferentBank(provider, _bankId);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 18),

            // Destination Bank (Self-Transfer) OR Category Selector
            if (_type == TransactionType.transfer) ...[
              const Text(
                'To Bank Account',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: banks.where((b) => b.id != _bankId).map((bank) {
                  final selected = _toBankId == bank.id;
                  final bColor = Color(bank.colorValue);
                  return ChoiceChip(
                    avatar: CircleAvatar(
                      backgroundColor: bColor,
                      radius: 6,
                    ),
                    label: Text(bank.name),
                    selected: selected,
                    selectedColor: bColor.withAlpha(35),
                    onSelected: (_) => setState(() => _toBankId = bank.id),
                  );
                }).toList(),
              ),
            ] else ...[
              Text(
                '${_type.label} Category',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...categories.map((cat) {
                    final selected = _categoryId == cat.id;
                    final cColor = Color(cat.colorValue);
                    return ChoiceChip(
                      avatar: Icon(
                        AppIcons.resolve(cat.iconCodePoint),
                        size: 16,
                        color: cColor,
                      ),
                      label: Text(cat.name),
                      selected: selected,
                      selectedColor: cColor.withAlpha(38),
                      onSelected: (_) => setState(() => _categoryId = cat.id),
                    );
                  }),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: const Text('New Category'),
                    onPressed: () => _quickCreateCategory(provider),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 18),

            // Date Picker Row
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              leading: const Icon(Icons.calendar_today_outlined),
              title: const Text('Date'),
              subtitle: Text(AppTheme.formatShortDate(_date)),
              trailing: const Icon(Icons.chevron_right),
              onTap: _pickDate,
            ),
            const SizedBox(height: 14),

            // Note
            TextFormField(
              controller: _noteController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Note (Optional)',
                hintText: 'e.g., Hostel lunch, Bike petrol, SIP',
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              height: 50,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: activeColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  _isEditing ? 'Update Entry' : 'Save ${_type.label}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
