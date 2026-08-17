/// Restaurant menu dish-type chips (show only when products exist).
enum RestaurantDishKind {
  dish,
  soup,
  staple,
  dessert,
  fruitJuice,
  drink,
}

extension RestaurantDishKindX on RestaurantDishKind {
  /// Stable key for UI / prefs.
  String get id {
    switch (this) {
      case RestaurantDishKind.dish:
        return 'dish';
      case RestaurantDishKind.soup:
        return 'soup';
      case RestaurantDishKind.staple:
        return 'staple';
      case RestaurantDishKind.dessert:
        return 'dessert';
      case RestaurantDishKind.fruitJuice:
        return 'fruitJuice';
      case RestaurantDishKind.drink:
        return 'drink';
    }
  }
}

abstract final class RestaurantDishKindClassifier {
  /// Classify by product id prefix + name/note keywords.
  /// Beverages (`j…`) → drink; food groups use name heuristics.
  static RestaurantDishKind classify({
    required String productId,
    required String name,
    String? note,
    String? categoryId,
  }) {
    final id = productId.trim().toLowerCase();
    if (id.startsWith('j')) {
      return RestaurantDishKind.drink;
    }

    final blob = '${name.toLowerCase()} ${(note ?? '').toLowerCase()} ${(categoryId ?? '').toLowerCase()}';

    if (_hasAny(blob, const [
      '果汁',
      '水果',
      'juice',
      'fruit',
      'smoothie',
      'ນ້ຳຫມາກ',
      'ໝາກໄມ້',
    ])) {
      return RestaurantDishKind.fruitJuice;
    }
    if (_hasAny(blob, const ['汤', '湯', 'soup', 'ຊຸບ', 'ຕົ້ມ'])) {
      return RestaurantDishKind.soup;
    }
    if (_hasAny(blob, const [
      '主食',
      '米饭',
      '白饭',
      '炒饭',
      '面',
      '麵',
      '粉',
      '饭',
      '飯',
      '馒头',
      '包子',
      'rice',
      'noodle',
      'pasta',
      'ເຂົ້າ',
      'ກະເທີຍມ',
    ])) {
      return RestaurantDishKind.staple;
    }
    if (_hasAny(blob, const [
      '甜品',
      '甜点',
      '蛋糕',
      '布丁',
      '冰淇淋',
      'dessert',
      'cake',
      'sweet',
      'ຂອງຫວານ',
    ])) {
      return RestaurantDishKind.dessert;
    }

    return RestaurantDishKind.dish;
  }

  static bool _hasAny(String blob, List<String> keys) {
    for (final k in keys) {
      if (blob.contains(k.toLowerCase())) return true;
    }
    return false;
  }
}
