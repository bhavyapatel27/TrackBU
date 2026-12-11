/// Represents one of the user's bank accounts (e.g., Salary Bank, UPI Bank).
class BankAccount {
  final int? id;
  final String name;
  final double openingBalance;
  final int colorValue;
  final String? accountHint;
  final int sortOrder;

  const BankAccount({
    this.id,
    required this.name,
    this.openingBalance = 0.0,
    required this.colorValue,
    this.accountHint,
    this.sortOrder = 0,
  });

  BankAccount copyWith({
    int? id,
    String? name,
    double? openingBalance,
    int? colorValue,
    String? accountHint,
    int? sortOrder,
  }) {
    return BankAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      openingBalance: openingBalance ?? this.openingBalance,
      colorValue: colorValue ?? this.colorValue,
      accountHint: accountHint ?? this.accountHint,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'opening_balance': openingBalance,
      'color_value': colorValue,
      'account_hint': accountHint,
      'sort_order': sortOrder,
    };
  }

  factory BankAccount.fromMap(Map<String, dynamic> map) {
    return BankAccount(
      id: map['id'] as int?,
      name: map['name'] as String,
      openingBalance: (map['opening_balance'] as num).toDouble(),
      colorValue: map['color_value'] as int,
      accountHint: map['account_hint'] as String?,
      sortOrder: (map['sort_order'] as int?) ?? 0,
    );
  }
}
