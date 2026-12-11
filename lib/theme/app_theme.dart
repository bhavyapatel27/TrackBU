import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/transaction_entry.dart';

/// App-wide color palette, Material 3 theme, and currency/date helpers.
class AppTheme {
  static const Color brandPrimary = Color(0xFF0F766E);
  static const Color brandSecondary = Color(0xFF0284C7);
  static const Color surfaceBg = Color(0xFFF5F7FA);

  static const Color incomeColor = Color(0xFF16A34A);
  static const Color expenseColor = Color(0xFFDC2626);
  static const Color investmentColor = Color(0xFF0284C7);
  static const Color transferColor = Color(0xFF7C3AED);

  static const Color budgetOkColor = Color(0xFF16A34A);
  static const Color budgetWarnColor = Color(0xFFD97706);
  static const Color budgetOverColor = Color(0xFFDC2626);

  static const List<int> paletteColors = [
    0xFF0F766E, // Teal
    0xFF0284C7, // Sky Blue
    0xFF2563EB, // Royal Blue
    0xFF7C3AED, // Purple
    0xFFD97706, // Amber
    0xFFEA580C, // Orange
    0xFF16A34A, // Green
    0xFFDB2777, // Pink
    0xFFDC2626, // Red
    0xFF4F46E5, // Indigo
  ];

  static final NumberFormat _inrWhole = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _inrDecimal = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static String formatInr(double amount, {bool showSign = false}) {
    final isNeg = amount < 0;
    final absVal = amount.abs();
    final isWhole = (absVal - absVal.roundToDouble()).abs() < 0.005;
    final formatted = isWhole
        ? _inrWhole.format(absVal.round())
        : _inrDecimal.format(absVal);
    if (isNeg) return '-$formatted';
    if (showSign && absVal > 0) return '+$formatted';
    return formatted;
  }

  static String formatMonthYear(DateTime month) {
    return DateFormat('MMMM yyyy').format(month);
  }

  static String formatShortDate(DateTime date) {
    return DateFormat('dd MMM yyyy').format(date);
  }

  static Color colorForType(TransactionType type) {
    switch (type) {
      case TransactionType.income:
        return incomeColor;
      case TransactionType.expense:
        return expenseColor;
      case TransactionType.investment:
        return investmentColor;
      case TransactionType.transfer:
        return transferColor;
    }
  }

  static ThemeData lightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: brandPrimary,
      brightness: Brightness.light,
      surface: surfaceBg,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surfaceBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF0F172A),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
    );
  }
}
