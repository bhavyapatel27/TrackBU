import 'package:flutter/material.dart';

/// Safe constant IconData registry so release icon tree-shaking succeeds cleanly.
class AppIcons {
  static const Map<int, IconData> _byCodePoint = {
    1: Icons.payments_outlined,
    2: Icons.card_giftcard_outlined,
    3: Icons.restaurant_outlined,
    4: Icons.local_gas_station_outlined,
    5: Icons.bed_outlined,
    6: Icons.home_outlined,
    7: Icons.shopping_bag_outlined,
    8: Icons.medical_services_outlined,
    9: Icons.trending_up_outlined,
    10: Icons.candlestick_chart_outlined,
    11: Icons.savings_outlined,
    12: Icons.account_balance_outlined,
    13: Icons.receipt_long_outlined,
    14: Icons.phone_android_outlined,
    15: Icons.school_outlined,
    16: Icons.sports_esports_outlined,
  };

  static const List<int> selectableIds = [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 1, 2, 13, 14, 15, 16, 12,
  ];

  static IconData resolve(int iconId) {
    return _byCodePoint[iconId] ?? Icons.category_outlined;
  }
}
