import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/core/formatters.dart';

void main() {
  final now = DateTime(2026, 12, 23);

  test('dateRange', () {
    String f(DateTime a, DateTime b) => Formatters.dateRange(a, b, now: now);
    expect(f(DateTime(2026, 12, 15), DateTime(2026, 12, 21)), '12-р сар 15–21');
    expect(f(DateTime(2026, 12, 15), DateTime(2026, 12, 15)), '12-р сар 15');
    expect(
      f(DateTime(2026, 11, 28), DateTime(2026, 12, 3)),
      '11-р сар 28 – 12-р сар 3',
    );
    expect(
      f(DateTime(2025, 12, 15), DateTime(2025, 12, 21)),
      '2025 12-р сар 15–21',
    );
  });

  test('weight, weightValue', () {
    expect(Formatters.weight(2.5), '2.5 кг');
    expect(Formatters.weightValue(3), '3');
    expect(Formatters.weightValue(1.25), '1.25');
  });
}
