import '../core/errors.dart';
import 'models/shipment.dart';
import 'models/shipment_status.dart';

/// Ачааны дүрмүүд. Зөрчвөл [RuleViolation] шиднэ.
abstract final class ShipmentRules {
  /// Засах, устгах нь зөвхөн «Бүртгүүлсэн» төлөвт.
  static void ensureModifiable(Shipment s) {
    if (s.status != ShipmentStatus.registered) {
      throw const RuleViolation(
        'Зөвхөн «Бүртгүүлсэн» төлөвтэй ачааг засах, устгах боломжтой.',
      );
    }
  }

  /// Төлөв зөвхөн нэг алхам урагш; жингүй ачаа «Тээвэрлэж байна» болохгүй.
  static void ensureTransition(Shipment s, ShipmentStatus to) {
    if (s.status.next != to) {
      throw RuleViolation(
        '«${s.status.label}» төлөвөөс зөвхөн дараагийн төлөв рүү шилжинэ.',
      );
    }
    if (to == ShipmentStatus.inTransit && !s.isWeighed) {
      throw const RuleViolation('Жинлээгүй ачааг тээвэрлэх боломжгүй.');
    }
  }

  /// Жинг зөвхөн «Агуулахад ирсэн» төлөвт, 0 < жин ≤ 1000.
  static void ensureWeighable(Shipment s, double weightKg) {
    if (s.status != ShipmentStatus.atWarehouse) {
      throw const RuleViolation(
        'Жинг зөвхөн «Агуулахад ирсэн» төлөвт оруулна.',
      );
    }
    if (weightKg <= 0 || weightKg > 1000) {
      throw const RuleViolation('Жин 0-ээс их, 1000 кг хүртэл.');
    }
  }
}
