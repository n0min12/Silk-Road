import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/core/errors.dart';
import 'package:silk_road/domain/models/shipment.dart';
import 'package:silk_road/domain/models/shipment_status.dart';
import 'package:silk_road/domain/shipment_rules.dart';

Shipment _s(ShipmentStatus status, {double? kg}) => Shipment(
  id: 1,
  ownerId: 1,
  trackingCode: 'AAAA1111',
  description: 'x',
  status: status,
  weightKg: kg,
  priceMnt: kg == null ? null : 3000,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final _violation = throwsA(isA<RuleViolation>());

void main() {
  test('засах, устгах нь зөвхөн «Бүртгүүлсэн» төлөвт', () {
    expect(
      () => ShipmentRules.ensureModifiable(_s(ShipmentStatus.registered)),
      returnsNormally,
    );
    for (final status in ShipmentStatus.values.skip(1)) {
      expect(() => ShipmentRules.ensureModifiable(_s(status)), _violation);
    }
  });

  test('төлөв зөвхөн нэг алхам урагш', () {
    final s = _s(ShipmentStatus.registered);
    expect(
      () => ShipmentRules.ensureTransition(s, ShipmentStatus.atWarehouse),
      returnsNormally,
    );
    expect(
      () => ShipmentRules.ensureTransition(s, ShipmentStatus.inTransit),
      _violation,
    );
    expect(
      () => ShipmentRules.ensureTransition(s, ShipmentStatus.registered),
      _violation,
    );
    expect(
      () => ShipmentRules.ensureTransition(
        _s(ShipmentStatus.delivered, kg: 1),
        ShipmentStatus.registered,
      ),
      _violation,
    );
  });

  test('жингүй ачаа «Тээвэрлэж байна» болохгүй', () {
    expect(
      () => ShipmentRules.ensureTransition(
        _s(ShipmentStatus.atWarehouse),
        ShipmentStatus.inTransit,
      ),
      _violation,
    );
    expect(
      () => ShipmentRules.ensureTransition(
        _s(ShipmentStatus.atWarehouse, kg: 2.5),
        ShipmentStatus.inTransit,
      ),
      returnsNormally,
    );
  });

  test('жинг зөвхөн «Агуулахад ирсэн» төлөвт, 0 < жин ≤ 1000', () {
    final s = _s(ShipmentStatus.atWarehouse);
    expect(() => ShipmentRules.ensureWeighable(s, 2.5), returnsNormally);
    expect(() => ShipmentRules.ensureWeighable(s, 1000), returnsNormally);
    expect(() => ShipmentRules.ensureWeighable(s, 0), _violation);
    expect(() => ShipmentRules.ensureWeighable(s, 1000.1), _violation);
    expect(
      () => ShipmentRules.ensureWeighable(_s(ShipmentStatus.registered), 2),
      _violation,
    );
  });
}
