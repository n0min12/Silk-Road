import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/domain/models/shipment.dart';
import 'package:silk_road/domain/models/shipment_status.dart';
import 'package:silk_road/domain/shipment_filter.dart';

Shipment _s(
  String code,
  ShipmentStatus status, {
  String name = 'Бат-Эрдэнэ',
  String phone = '99112233',
  DateTime? at,
}) => Shipment(
  id: code.hashCode,
  ownerId: 1,
  trackingCode: code,
  description: '',
  status: status,
  createdAt: at ?? DateTime(2026, 12, 18, 9),
  updatedAt: at ?? DateTime(2026, 12, 18, 9),
  ownerName: name,
  ownerPhone: phone,
);

void main() {
  final a = _s('YT2026120501CN', ShipmentStatus.inTransit);
  final b = _s(
    'LP2026120503CN',
    ShipmentStatus.registered,
    name: 'Номин',
    phone: '88114422',
    at: DateTime(2026, 12, 21, 23, 59),
  );
  final c = _s(
    'AB12345678',
    ShipmentStatus.inTransit,
    at: DateTime(2026, 12, 22),
  );
  final all = [a, b, c];

  List<String> codes(ShipmentFilter f) =>
      all.where(f.matches).map((s) => s.trackingCode).toList();

  test('шүүлтгүй бол бүгд', () {
    const f = ShipmentFilter();
    expect(f.isActive, isFalse);
    expect(codes(f), hasLength(3));
  });

  test('төлвөөр', () {
    expect(codes(const ShipmentFilter(status: ShipmentStatus.inTransit)), [
      'YT2026120501CN',
      'AB12345678',
    ]);
  });

  test('трак код: жижиг үсэг, зайтай ч олно', () {
    expect(codes(const ShipmentFilter(query: 'yt 2026')), ['YT2026120501CN']);
  });

  test('утас ба нэрээр', () {
    expect(codes(const ShipmentFilter(query: '8811')), ['LP2026120503CN']);
    expect(codes(const ShipmentFilter(query: 'номин')), ['LP2026120503CN']);
  });

  test('хугацаа: эхлэл, төгсгөлийн өдөр бүтнээрээ орно', () {
    final f = ShipmentFilter(
      from: DateTime(2026, 12, 18),
      to: DateTime(2026, 12, 21),
    );
    expect(codes(f), ['YT2026120501CN', 'LP2026120503CN']);
  });

  test('нөхцөлүүд хамт; чипийн тоо төлвийг тооцохгүй', () {
    final f = ShipmentFilter(
      status: ShipmentStatus.registered,
      query: '9911',
      from: DateTime(2026, 12, 1),
    );
    expect(codes(f), isEmpty);
    // «9911» утастай ачаа хоёул «Тээвэрлэж байна» → тэр чип дээр 2.
    expect(all.where(f.matchesExceptStatus), [a, c]);
  });
}
