import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/trackbu_provider.dart';
import 'add_transaction_screen.dart';
import 'budgets_screen.dart';
import 'dashboard_screen.dart';
import 'settings_screen.dart';
import 'transactions_screen.dart';

/// Top-level navigation shell with 4 tabs, Privacy Eye toggle, and quick-add FAB.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  int? _historyBankFilterId;

  static const _titles = [
    'TrackBU',
    'Transactions',
    'Budgets',
    'Manage',
  ];

  void _openBankHistory(int bankId) {
    setState(() {
      _historyBankFilterId = bankId;
      _tabIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackBuProvider>();
    final hidden = provider.hideBalances;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            if (_tabIndex == 0)
              Container(
                width: 28,
                height: 28,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            Text(
              _titles[_tabIndex],
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          if (provider.isCloudBacked)
            IconButton(
              tooltip: 'Sync with Supabase',
              icon: provider.isSyncing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
              onPressed: provider.isSyncing ? null : provider.refreshData,
            ),
          IconButton(
            tooltip: hidden ? 'Show balances' : 'Hide balances',
            icon: Icon(
              hidden
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
            onPressed: provider.toggleHideBalances,
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          DashboardScreen(
            onBankTapped: _openBankHistory,
            onSeeAllTransactions: () => setState(() {
              _historyBankFilterId = null;
              _tabIndex = 1;
            }),
            onSeeAllBudgets: () => setState(() => _tabIndex = 2),
            onOpenManage: () => setState(() => _tabIndex = 3),
          ),
          TransactionsScreen(
            initialBankFilterId: _historyBankFilterId,
          ),
          const BudgetsScreen(),
          const SettingsScreen(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const AddTransactionScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) {
          setState(() {
            if (idx != 1) _historyBankFilterId = null;
            _tabIndex = idx;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Budgets',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'Manage',
          ),
        ],
      ),
    );
  }
}
