/// Accounting type for a transaction.
enum TransactionType {
  expense('expense', 'Expense'),
  income('income', 'Income'),
  investment('investment', 'Investment'),
  transfer('transfer', 'Self-Transfer');

  const TransactionType(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static TransactionType fromDb(String value) {
    return TransactionType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => TransactionType.expense,
    );
  }
}

/// A manual income, expense, investment, or bank-to-bank self-transfer record.
class TransactionEntry {
  final int? id;
  final TransactionType type;
  final double amount;
  final int bankId;
  final int? toBankId;
  final int? categoryId;
  final DateTime date;
  final String note;
  final DateTime createdAt;

  const TransactionEntry({
    this.id,
    required this.type,
    required this.amount,
    required this.bankId,
    this.toBankId,
    this.categoryId,
    required this.date,
    this.note = '',
    required this.createdAt,
  });

  TransactionEntry copyWith({
    int? id,
    TransactionType? type,
    double? amount,
    int? bankId,
    int? toBankId,
    bool clearToBankId = false,
    int? categoryId,
    bool clearCategoryId = false,
    DateTime? date,
    String? note,
    DateTime? createdAt,
  }) {
    return TransactionEntry(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      bankId: bankId ?? this.bankId,
      toBankId: clearToBankId ? null : (toBankId ?? this.toBankId),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      date: date ?? this.date,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type.dbValue,
      'amount': amount,
      'bank_id': bankId,
      'to_bank_id': toBankId,
      'category_id': categoryId,
      'date_iso': date.toUtc().toIso8601String(),
      'note': note,
      'created_at_iso': createdAt.toUtc().toIso8601String(),
    };
  }

  factory TransactionEntry.fromMap(Map<String, dynamic> map) {
    final createdRaw = (map['created_at_iso'] ?? map['created_at']) as String?;
    return TransactionEntry(
      id: map['id'] as int?,
      type: TransactionType.fromDb(map['type'] as String),
      amount: (map['amount'] as num).toDouble(),
      bankId: map['bank_id'] as int,
      toBankId: map['to_bank_id'] as int?,
      categoryId: map['category_id'] as int?,
      date: DateTime.parse(map['date_iso'] as String).toLocal(),
      note: (map['note'] as String?) ?? '',
      createdAt: createdRaw != null
          ? DateTime.parse(createdRaw).toLocal()
          : DateTime.now(),
    );
  }
}
