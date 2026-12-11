import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/bank_account.dart';
import '../models/category_item.dart';
import '../providers/trackbu_provider.dart';
import '../services/biometric_service.dart';
import '../services/export_service.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

/// Manage Banks (add Bank 2, 3, 4...), Categories, Security, Backup & Reset.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _showBankDialog(
    BuildContext context,
    TrackBuProvider provider, {
    BankAccount? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final hintCtrl = TextEditingController(text: existing?.accountHint ?? '');
    final balCtrl = TextEditingController(
      text: existing != null ? existing.openingBalance.toStringAsFixed(0) : '0',
    );
    int selectedColor = existing?.colorValue ?? AppTheme.paletteColors.first;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add Bank Account' : 'Edit Bank'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Bank Name',
                    hintText: 'e.g., SBI UPI, ICICI Savings',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hintCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Short Note (Optional)',
                    hintText: 'e.g., Daily UPI expenses',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: balCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Opening Balance (₹)',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Color Tag',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppTheme.paletteColors.map((c) {
                    final isSelected = c == selectedColor;
                    return GestureDetector(
                      onTap: () => setState(() => selectedColor = c),
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: Color(c),
                        child: isSelected
                            ? const Icon(
                                Icons.check,
                                size: 16,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            if (existing?.id != null)
              TextButton(
                onPressed: () async {
                  final err = await provider.deleteBank(existing!.id!);
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx, false);
                  if (err != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(err)),
                    );
                  }
                },
                child: const Text(
                  'Delete',
                  style: TextStyle(color: AppTheme.expenseColor),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final opening = double.tryParse(balCtrl.text.trim()) ?? 0;
      await provider.saveBank(
        BankAccount(
          id: existing?.id,
          name: nameCtrl.text.trim(),
          accountHint: hintCtrl.text.trim(),
          openingBalance: opening,
          colorValue: selectedColor,
          sortOrder: existing?.sortOrder ?? provider.banks.length,
        ),
      );
    }
  }

  Future<void> _showCategoryDialog(
    BuildContext context,
    TrackBuProvider provider, {
    CategoryItem? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final budgetCtrl = TextEditingController(
      text: existing != null && existing.monthlyBudget > 0
          ? existing.monthlyBudget.round().toString()
          : '',
    );
    CategoryKind kind = existing?.kind ?? CategoryKind.expense;
    int selectedColor = existing?.colorValue ?? AppTheme.paletteColors[5];
    int selectedIcon = existing?.iconCodePoint ?? AppIcons.selectableIds.first;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add Category' : 'Edit Category'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (existing == null) ...[
                  Wrap(
                    spacing: 6,
                    children: CategoryKind.values.map((k) {
                      return ChoiceChip(
                        label: Text(k.label),
                        selected: kind == k,
                        onSelected: (_) => setState(() => kind = k),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Category Name',
                    hintText: 'e.g., Food, Travel, Mutual Funds',
                  ),
                ),
                if (kind != CategoryKind.income) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: budgetCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: kind == CategoryKind.investment
                          ? 'Monthly Goal (Optional)'
                          : 'Monthly Budget (Optional)',
                      prefixText: '₹ ',
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                const Text(
                  'Color',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppTheme.paletteColors.map((c) {
                    return GestureDetector(
                      onTap: () => setState(() => selectedColor = c),
                      child: CircleAvatar(
                        radius: 13,
                        backgroundColor: Color(c),
                        child: c == selectedColor
                            ? const Icon(
                                Icons.check,
                                size: 14,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Icon',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppIcons.selectableIds.map((iconId) {
                    final selected = iconId == selectedIcon;
                    return InkWell(
                      onTap: () => setState(() => selectedIcon = iconId),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: selected
                              ? Color(selectedColor).withAlpha(45)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                          border: selected
                              ? Border.all(color: Color(selectedColor))
                              : null,
                        ),
                        child: Icon(
                          AppIcons.resolve(iconId),
                          size: 18,
                          color: selected
                              ? Color(selectedColor)
                              : const Color(0xFF475569),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            if (existing?.id != null)
              TextButton(
                onPressed: () async {
                  final err = await provider.deleteCategory(existing!.id!);
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx, false);
                  if (err != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(err)),
                    );
                  }
                },
                child: const Text(
                  'Delete',
                  style: TextStyle(color: AppTheme.expenseColor),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final budget = double.tryParse(budgetCtrl.text.trim()) ?? 0;
      await provider.saveCategory(
        CategoryItem(
          id: existing?.id,
          name: nameCtrl.text.trim(),
          kind: kind,
          colorValue: selectedColor,
          iconCodePoint: selectedIcon,
          monthlyBudget: kind == CategoryKind.income ? 0 : budget,
          sortOrder: existing?.sortOrder ?? provider.categories.length,
        ),
      );
    }
  }

  Future<void> _toggleBiometricLock(
    BuildContext context,
    TrackBuProvider provider,
    bool enable,
  ) async {
    if (!enable) {
      await provider.setBiometricLockEnabled(false);
      return;
    }

    final supported = await BiometricService.isSupported();
    if (!supported) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No screen lock or biometric authentication found on this phone.',
            ),
          ),
        );
      }
      return;
    }

    final verified = await BiometricService.authenticate(
      reason: 'Confirm fingerprint or device PIN to enable App Lock',
    );
    if (verified) {
      await provider.setBiometricLockEnabled(true);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification cancelled.')),
      );
    }
  }

  Future<void> _confirmReset(
    BuildContext context,
    TrackBuProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Start Fresh?'),
        content: const Text(
          'This removes all banks, categories, and transactions and restarts the 3-step guided setup. Export a backup first if needed.',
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
            child: const Text('Reset & Restart Setup'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await provider.resetToOnboarding();
    }
  }

  Future<void> _exportCsv(
    BuildContext context,
    TrackBuProvider provider,
  ) async {
    final csv = provider.generateCsv();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    await ExportService.shareTextFile(
      content: csv,
      fileName: 'TrackBU_Expenses_$stamp.csv',
      subject: 'TrackBU Expense Export',
    );
  }

  Future<void> _exportJson(
    BuildContext context,
    TrackBuProvider provider,
  ) async {
    final jsonText = provider.generateJsonBackup();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    await ExportService.shareTextFile(
      content: jsonText,
      fileName: 'TrackBU_Backup_$stamp.json',
      subject: 'TrackBU Full Backup',
    );
  }

  Future<void> _restoreJsonDialog(
    BuildContext context,
    TrackBuProvider provider,
  ) async {
    final ctrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Backup (JSON)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Paste a TrackBU JSON backup below. This replaces current data.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: '{"app": "TrackBU", ...}',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await provider.restoreFromJson(ctrl.text.trim());
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Backup restored successfully.')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Restore failed: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackBuProvider>();
    final balances = provider.bankBalances;
    final hidden = provider.hideBalances;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // Cloud Account (Supabase)
        if (provider.isCloudBacked) ...[
          const Text(
            'Cloud Account (Supabase)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.cloud_done_outlined,
                    color: AppTheme.brandPrimary,
                  ),
                  title: Text(
                    provider.currentUserEmail ?? 'Signed In',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Synced with Supabase PostgreSQL'),
                  trailing: IconButton(
                    icon: const Icon(Icons.sync_rounded),
                    tooltip: 'Sync now',
                    onPressed: provider.refreshData,
                  ),
                ),
                if (provider.hasLocalDataToImport) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.cloud_upload_outlined),
                    title: const Text('Import Local Phone Data'),
                    subtitle: const Text(
                      'Upload previous v1 local banks & transactions',
                    ),
                    onTap: () async {
                      final count = await provider.importLocalDataToCloud();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Imported $count transactions to Supabase.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: AppTheme.expenseColor,
                  ),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(color: AppTheme.expenseColor),
                  ),
                  onTap: () async {
                    await Supabase.instance.client.auth.signOut();
                    provider.clearInMemoryState();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],

        // Bank Accounts
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Bank Accounts',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            TextButton.icon(
              onPressed: () => _showBankDialog(context, provider),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Bank'),
            ),
          ],
        ),
        ...provider.banks.map((bank) {
          final bal = balances[bank.id] ?? bank.openingBalance;
          return Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Color(bank.colorValue),
                radius: 10,
              ),
              title: Text(
                bank.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                hidden
                    ? 'Balance: ₹ ••••'
                    : 'Opening: ${AppTheme.formatInr(bank.openingBalance)} • Current: ${AppTheme.formatInr(bal)}',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.edit_outlined, size: 18),
              onTap: () => _showBankDialog(context, provider, existing: bank),
            ),
          );
        }),
        const SizedBox(height: 18),

        // Categories
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Categories',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            TextButton.icon(
              onPressed: () => _showCategoryDialog(context, provider),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Category'),
            ),
          ],
        ),
        ...provider.categories.map((cat) {
          final cColor = Color(cat.colorValue);
          return Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: ListTile(
              leading: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: cColor.withAlpha(30),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  AppIcons.resolve(cat.iconCodePoint),
                  color: cColor,
                  size: 18,
                ),
              ),
              title: Text(
                cat.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                cat.monthlyBudget > 0
                    ? '${cat.kind.label} • Budget ${hidden ? '₹ ••••' : AppTheme.formatInr(cat.monthlyBudget)}'
                    : cat.kind.label,
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.edit_outlined, size: 18),
              onTap: () => _showCategoryDialog(context, provider, existing: cat),
            ),
          );
        }),
        const SizedBox(height: 18),

        // Security & Privacy
        const Text(
          'Security & Privacy',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.fingerprint),
                title: const Text('Biometric / Device PIN Lock'),
                subtitle: const Text('Require fingerprint or PIN when opening TrackBU'),
                value: provider.biometricLockEnabled,
                onChanged: (val) => _toggleBiometricLock(context, provider, val),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.visibility_off_outlined),
                title: const Text('Hide Balances'),
                subtitle: const Text('Mask ₹ amounts across the app'),
                value: provider.hideBalances,
                onChanged: (_) => provider.toggleHideBalances(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Backup, Export & Reset
        const Text(
          'Export, Backup & Reset',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.table_chart_outlined),
                title: const Text('Export CSV (Excel)'),
                subtitle: const Text('Share or save all transactions as CSV'),
                onTap: () => _exportCsv(context, provider),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: const Text('Share Full JSON Backup'),
                subtitle: const Text('Includes banks, categories & entries'),
                onTap: () => _exportJson(context, provider),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.copy_all_outlined),
                title: const Text('Copy Backup JSON'),
                subtitle: const Text('Copy backup text to clipboard'),
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(text: provider.generateJsonBackup()),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Backup JSON copied to clipboard.'),
                      ),
                    );
                  }
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.restore_outlined),
                title: const Text('Restore from JSON Backup'),
                subtitle: const Text('Paste a saved JSON backup to restore'),
                onTap: () => _restoreJsonDialog(context, provider),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.restart_alt_rounded,
                  color: AppTheme.expenseColor,
                ),
                title: const Text(
                  'Start Fresh (Guided Setup)',
                  style: TextStyle(color: AppTheme.expenseColor),
                ),
                subtitle: const Text('Clear all data and re-run setup wizard'),
                onTap: () => _confirmReset(context, provider),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
