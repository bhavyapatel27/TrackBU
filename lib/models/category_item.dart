/// Kind of category for classifying transactions and budgets.
enum CategoryKind {
  income('income', 'Income'),
  expense('expense', 'Expense'),
  investment('investment', 'Investment');

  const CategoryKind(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static CategoryKind fromDb(String value) {
    return CategoryKind.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => CategoryKind.expense,
    );
  }
}

/// Represents a transaction category with an optional recurring monthly budget.
class CategoryItem {
  final int? id;
  final String name;
  final CategoryKind kind;
  final int colorValue;
  final int iconCodePoint;
  final double monthlyBudget;
  final int sortOrder;

  const CategoryItem({
    this.id,
    required this.name,
    required this.kind,
    required this.colorValue,
    required this.iconCodePoint,
    this.monthlyBudget = 0.0,
    this.sortOrder = 0,
  });

  CategoryItem copyWith({
    int? id,
    String? name,
    CategoryKind? kind,
    int? colorValue,
    int? iconCodePoint,
    double? monthlyBudget,
    int? sortOrder,
  }) {
    return CategoryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      colorValue: colorValue ?? this.colorValue,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'kind': kind.dbValue,
      'color_value': colorValue,
      'icon_code_point': iconCodePoint,
      'monthly_budget': monthlyBudget,
      'sort_order': sortOrder,
    };
  }

  factory CategoryItem.fromMap(Map<String, dynamic> map) {
    return CategoryItem(
      id: map['id'] as int?,
      name: map['name'] as String,
      kind: CategoryKind.fromDb(map['kind'] as String),
      colorValue: map['color_value'] as int,
      iconCodePoint: map['icon_code_point'] as int,
      monthlyBudget: ((map['monthly_budget'] as num?) ?? 0).toDouble(),
      sortOrder: (map['sort_order'] as int?) ?? 0,
    );
  }
}
