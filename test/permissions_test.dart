import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/domain/models/app_user.dart';
import 'package:silk_road/domain/models/shipment.dart';
import 'package:silk_road/domain/models/shipment_status.dart';
import 'package:silk_road/domain/permissions.dart';

AppUser _user(int id, {bool admin = false}) => AppUser(
  id: id,
  name: 'u$id',
  phone: '9911223$id',
  role: admin ? UserRole.admin : UserRole.user,
  createdAt: DateTime(2026),
);

Shipment _shipment({
  int ownerId = 1,
  ShipmentStatus status = ShipmentStatus.registered,
}) => Shipment(
  id: 1,
  ownerId: ownerId,
  trackingCode: 'AAAA1111',
  description: 'x',
  status: status,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  final owner = _user(1);
  final other = _user(2);
  final admin = _user(3, admin: true);

  test('хэрэглэгч зөвхөн өөрийн ачааг, админ бүгдийг харна', () {
    expect(Permissions.canView(owner, _shipment()), isTrue);
    expect(Permissions.canView(other, _shipment()), isFalse);
    expect(Permissions.canView(admin, _shipment()), isTrue);
  });

  test('ачааг зөвхөн хэрэглэгч нэмнэ', () {
    expect(Permissions.canCreate(owner), isTrue);
    expect(Permissions.canCreate(admin), isFalse);
  });

  test('засах, устгах: зөвхөн эзэмшигч, зөвхөн «Бүртгүүлсэн» төлөвт', () {
    expect(Permissions.canEdit(owner, _shipment()), isTrue);
    expect(Permissions.canDelete(owner, _shipment()), isTrue);

    expect(Permissions.canEdit(other, _shipment()), isFalse);
    expect(Permissions.canEdit(admin, _shipment()), isFalse);
    expect(Permissions.canDelete(admin, _shipment()), isFalse);

    for (final status in ShipmentStatus.values.skip(1)) {
      final s = _shipment(status: status);
      expect(Permissions.canEdit(owner, s), isFalse, reason: status.name);
      expect(Permissions.canDelete(owner, s), isFalse, reason: status.name);
    }
  });

  test('төлөв, жинг зөвхөн админ удирдана', () {
    expect(Permissions.canManage(admin), isTrue);
    expect(Permissions.canManage(owner), isFalse);
  });
}
