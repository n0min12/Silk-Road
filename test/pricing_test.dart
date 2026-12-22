import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/core/config.dart';
import 'package:silk_road/domain/pricing.dart';

void main() {
  test('тариф = 2500 + 100 × оюутны кодын сүүлийн цифр', () {
    expect(Pricing.tariffPerKg, 2500 + 100 * AppConfig.studentCodeLastDigit);
  });

  test('үнэ = жин × тариф', () {
    expect(Pricing.priceFor(2.5), (2.5 * Pricing.tariffPerKg).round());
    expect(Pricing.priceFor(10), 10 * Pricing.tariffPerKg);
  });

  test('хөнгөн ачаа хамгийн багадаа 3000₮', () {
    expect(Pricing.priceFor(0.1), 3000);
    expect(Pricing.priceFor(0.5), greaterThanOrEqualTo(3000));
  });

  test('бутархай жинг зөв бөөрөнхийлнө', () {
    // 1.15 × 3000 = 3449.999… → 3450
    expect(Pricing.priceFor(1.15), (1.15 * Pricing.tariffPerKg).round());
  });

  test('0 эсвэл сөрөг жин хүлээн авахгүй', () {
    expect(() => Pricing.priceFor(0), throwsArgumentError);
    expect(() => Pricing.priceFor(-1), throwsArgumentError);
  });
}
