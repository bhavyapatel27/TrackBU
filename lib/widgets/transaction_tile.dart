import 'package:flutter/material.dart';

import '../models/bank_account.dart';
import '../models/category_item.dart';
import '../models/transaction_entry.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

/// List tile displaying a single income, expense, investment, or transfer entry.
class TransactionTile extends StatelessWidget {
  final TransactionEntry entry;
  final BankAccount? bank;
  final BankAccount? toBank;
  final CategoryItem? category;
  final bool hideAmount;
  final VoidCallback? onTap;

  const TransactionTile({
    super.key,
    required this.entry,
    required this.bank,
    required this.toBank,
    required this.category,
    this.hideAmount = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final typeColor = AppTheme.colorForType(entry.type);
    final isTransfer = entry.type == TransactionType.transfer;
    final title = isTransfer
        ? '${bank?.name ?? 'Bank'} → ${toBank?.name ?? 'Bank'}'
        : (category?.name ?? entry.type.label);

    final icon = isTransfer
        ? Icons.swap_horiz_rounded
        : (category != null
            ? AppIcons.resolve(category!.iconCodePoint)
            : Icons.receipt_long_outlined);

    final iconColor = isTransfer
        ? AppTheme.transferColor
        : (category != null ? Color(category!.colorValue) : typeColor);

    final amountPrefix = switch (entry.type) {
      TransactionType.income => '+',
      TransactionType.expense => '-',
      TransactionType.investment => '→',
      TransactionType.transfer => '⇄',
    };

    final subtitleParts = <String>[
      if (!isTransfer) bank?.name ?? 'Unknown bank',
      AppTheme.formatShortDate(entry.date),
      if (entry.note.trim().isNotEmpty) entry.note.trim(),
    ];

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withAlpha(28),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitleParts.join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    hideAmount
                        ? '₹ ••••'
                        : '$amountPrefix ${AppTheme.formatInr(entry.amount)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: typeColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.type.label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
