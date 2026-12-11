import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_entry.dart';
import '../providers/trackbu_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';

/// Filterable history screen across months, banks, types, and search notes.
class TransactionsScreen extends StatefulWidget {
  final int? initialBankFilterId;

  const TransactionsScreen({super.key, this.initialBankFilterId});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _searchController = TextEditingController();
  TransactionType? _typeFilter;
  int? _bankFilterId;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _bankFilterId = widget.initialBankFilterId;
  }

  @override
  void didUpdateWidget(covariant TransactionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialBankFilterId != oldWidget.initialBankFilterId) {
      _bankFilterId = widget.initialBankFilterId;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackBuProvider>();
    final monthTxs = provider.currentMonthTransactions;
    final hidden = provider.hideBalances;
    final availableTypes = provider.banks.length >= 2
        ? TransactionType.values
        : TransactionType.values
            .where((t) => t != TransactionType.transfer)
            .toList();

    final filtered = monthTxs.where((tx) {
      if (_typeFilter != null && tx.type != _typeFilter) return false;
      if (_bankFilterId != null &&
          tx.bankId != _bankFilterId &&
          tx.toBankId != _bankFilterId) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final catName =
            (provider.categoryById(tx.categoryId)?.name ?? '').toLowerCase();
        final bankName =
            (provider.bankById(tx.bankId)?.name ?? '').toLowerCase();
        final toBankName =
            (provider.bankById(tx.toBankId)?.name ?? '').toLowerCase();
        final note = tx.note.toLowerCase();
        if (!catName.contains(q) &&
            !bankName.contains(q) &&
            !toBankName.contains(q) &&
            !note.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    final filteredTotal =
        filtered.fold<double>(0, (sum, tx) => sum + tx.amount);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              // Month Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: provider.previousMonth,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text(
                      AppTheme.formatMonthYear(provider.selectedMonth),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    IconButton(
                      onPressed: provider.nextMonth,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Search Box
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
                decoration: InputDecoration(
                  hintText: 'Search notes, category, or bank...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
              const SizedBox(height: 10),

              // Type Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('All Types'),
                      selected: _typeFilter == null,
                      onSelected: (_) => setState(() => _typeFilter = null),
                    ),
                    const SizedBox(width: 6),
                    ...availableTypes.map((t) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text(t.label),
                          selected: _typeFilter == t,
                          onSelected: (_) => setState(
                            () => _typeFilter = _typeFilter == t ? null : t,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              if (provider.banks.length > 1) ...[
                const SizedBox(height: 6),
                // Bank Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('All Banks'),
                        selected: _bankFilterId == null,
                        onSelected: (_) => setState(() => _bankFilterId = null),
                      ),
                      const SizedBox(width: 6),
                      ...provider.banks.map((b) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            avatar: CircleAvatar(
                              backgroundColor: Color(b.colorValue),
                              radius: 5,
                            ),
                            label: Text(b.name),
                            selected: _bankFilterId == b.id,
                            onSelected: (_) => setState(
                              () => _bankFilterId =
                                  _bankFilterId == b.id ? null : b.id,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${filtered.length} transactions',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Sum: ${hidden ? '₹ ••••' : AppTheme.formatInr(filteredTotal)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No matching transactions for ${AppTheme.formatMonthYear(provider.selectedMonth)}.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final tx = filtered[index];
                    return TransactionTile(
                      entry: tx,
                      bank: provider.bankById(tx.bankId),
                      toBank: provider.bankById(tx.toBankId),
                      category: provider.categoryById(tx.categoryId),
                      hideAmount: hidden,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AddTransactionScreen(existing: tx),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
