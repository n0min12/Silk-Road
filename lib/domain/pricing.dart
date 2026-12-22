import 'dart:math';

import '../core/config.dart';

/// Ачааны үнэ: жин × тариф, хамгийн багадаа [AppConfig.minPriceMnt].
abstract final class Pricing {
  static const tariffPerKg = AppConfig.tariffPerKg;
  static const minPrice = AppConfig.minPriceMnt;

  /// 2.5 кг → 7,500₮; 0.3 кг → 3,000₮ (доод хэмжээ).
  static int priceFor(double weightKg) {
    if (weightKg <= 0) {
      throw ArgumentError.value(weightKg, 'weightKg', 'Жин 0-ээс их байна');
    }
    return max(minPrice, (weightKg * tariffPerKg).round());
  }
}
