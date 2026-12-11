import 'package:flutter/material.dart';

import '../models/bank_account.dart';
import '../theme/app_theme.dart';

/// Card showing one of the user's bank accounts and its calculated live balance.
class BankBalanceCard extends StatelessWidget {
  final BankAccount bank;
  final double balance;
  final bool hideBalance;
  final VoidCallback? onTap;

  const BankBalanceCard({
    super.key,
    required this.bank,
    required this.balance,
    this.hideBalance = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bankColor = Color(bank.colorValue);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: bankColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      bank.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                hideBalance ? '₹ ••••' : AppTheme.formatInr(balance),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: (!hideBalance && balance < 0)
                      ? AppTheme.expenseColor
                      : const Color(0xFF0F172A),
                ),
              ),
              if (bank.accountHint != null && bank.accountHint!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    bank.accountHint!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
