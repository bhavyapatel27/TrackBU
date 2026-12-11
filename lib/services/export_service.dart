import 'dart:convert';
import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/bank_account.dart';
import '../models/category_item.dart';
import '../models/transaction_entry.dart';

class ParsedBackup {
  final List<BankAccount> banks;
  final List<CategoryItem> categories;
  final List<TransactionEntry> transactions;
  final double overallMonthlyBudget;

  const ParsedBackup({
    required this.banks,
    required this.categories,
    required this.transactions,
    required this.overallMonthlyBudget,
  });
}

/// CSV export & JSON backup/restore utilities.
class ExportService {
  static String buildCsv({
    required List<TransactionEntry> transactions,
    required List<BankAccount> banks,
    required List<CategoryItem> categories,
  }) {
    final bankMap = {for (final b in banks) b.id: b.name};
    final catMap = {for (final c in categories) c.id: c.name};
    final dateFmt = DateFormat('yyyy-MM-dd');

    final buffer = StringBuffer();
    buffer.writeln('Date,Type,Amount,Bank,To Bank,Category,Note');

    for (final tx in transactions) {
      final dateStr = dateFmt.format(tx.date);
      final bankName = bankMap[tx.bankId] ?? 'Unknown';
      final toBankName =
          tx.toBankId != null ? (bankMap[tx.toBankId] ?? '') : '';
      final catName =
          tx.categoryId != null ? (catMap[tx.categoryId] ?? '') : '';

      buffer.writeln([
        _csvCell(dateStr),
        _csvCell(tx.type.label),
        tx.amount.toStringAsFixed(2),
        _csvCell(bankName),
        _csvCell(toBankName),
        _csvCell(catName),
        _csvCell(tx.note),
      ].join(','));
    }

    return buffer.toString();
  }

  static String _csvCell(String raw) {
    final escaped = raw.replaceAll('"', '""');
    if (escaped.contains(',') ||
        escaped.contains('"') ||
        escaped.contains('\n')) {
      return '"$escaped"';
    }
    return escaped;
  }

  static String buildJsonBackup({
    required List<BankAccount> banks,
    required List<CategoryItem> categories,
    required List<TransactionEntry> transactions,
    required double overallMonthlyBudget,
  }) {
    final payload = {
      'app': 'TrackBU',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'overall_monthly_budget': overallMonthlyBudget,
      'banks': banks.map((b) => b.toMap()).toList(),
      'categories': categories.map((c) => c.toMap()).toList(),
      'transactions': transactions.map((t) => t.toMap()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static ParsedBackup parseJsonBackup(String jsonText) {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid TrackBU backup format.');
    }
    if (decoded['app'] != 'TrackBU') {
      throw const FormatException('This JSON is not a TrackBU backup.');
    }

    final banksRaw = decoded['banks'] as List<dynamic>? ?? [];
    final catsRaw = decoded['categories'] as List<dynamic>? ?? [];
    final txRaw = decoded['transactions'] as List<dynamic>? ?? [];
    final overallBudget =
        ((decoded['overall_monthly_budget'] as num?) ?? 0).toDouble();

    final banks = banksRaw
        .map((e) => BankAccount.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final categories = catsRaw
        .map((e) => CategoryItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final transactions = txRaw
        .map(
          (e) => TransactionEntry.fromMap(Map<String, dynamic>.from(e as Map)),
        )
        .toList();

    if (banks.isEmpty || categories.isEmpty) {
      throw const FormatException(
        'Backup must contain at least one bank and one category.',
      );
    }

    return ParsedBackup(
      banks: banks,
      categories: categories,
      transactions: transactions,
      overallMonthlyBudget: overallBudget,
    );
  }

  static Future<void> shareTextFile({
    required String content,
    required String fileName,
    required String subject,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(content);
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: subject,
    );
  }
}
