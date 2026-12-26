import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/core/errors.dart';
import 'package:silk_road/domain/models/app_user.dart';
import 'package:silk_road/domain/models/shipment.dart';
import 'package:silk_road/domain/models/shipment_status.dart';
import 'package:silk_road/state/admin_shipments_provider.dart';
import 'package:silk_road/state/shipment_detail_provider.dart';
import 'package:silk_road/state/user_shipments_provider.dart';

import 'fakes/memory_shipment_repository.dart';

AppUser _u(int id, String phone, {UserRole role = UserRole.user}) => AppUser(
  id: id,
  name: 'U$id',
  phone: phone,
  role: role,
  createdAt: DateTime(2026),
);

final alice = _u(1, '99112233');
final bob = _u(2, '88112233');
final admin = _u(100, '99000000', role: UserRole.admin);

/// Хариуг гараар суллах боломжтой repository: уралдааны нөхцөл шалгахад.
class _SlowRepo extends MemoryShipmentRepository {
  final pending = <Completer<void>>[];

  @override
  Future<List<Shipment>> listByOwner(int ownerId) async {
    final c = Completer<void>();
    pending.add(c);
    await c.future;
    return super.listByOwner(ownerId);
  }
}

void main() {
  group('UserShipmentsProvider', () {
    test('нэвтэрмэгц ачаална; нийт ба төлөх дүн', () async {
      final repo = MemoryShipmentRepository()
        ..seed(ownerId: 1, code: 'AAAA1111')
        ..seed(
          ownerId: 1,
          code: 'BBBB2222',
          status: ShipmentStatus.inTransit,
          weightKg: 2.5,
        )
        ..seed(
          ownerId: 1,
          code: 'CCCC3333',
          status: ShipmentStatus.delivered,
          weightKg: 4,
        )
        ..seed(ownerId: 2, code: 'DDDD4444');
      final p = UserShipmentsProvider(repo)..setUser(alice);
      expect(p.initialLoading, isTrue);
      await pumpEventQueue();

      expect(p.total, 3); // Бобынх орохгүй
      // Олгосон ачаа төлөгдсөнд тооцогдоно: зөвхөн 7,500₮.
      expect(p.unpaidTotal, 7500);
      expect(p.countOf(ShipmentStatus.inTransit), 1);
    });

    test('хэрэглэгч солигдвол хуучин хариу шинэ жагсаалтыг дарахгүй', () async {
      final repo = _SlowRepo()
        ..seed(ownerId: 1, code: 'ALICE111')
        ..seed(ownerId: 2, code: 'BOB22222');
      final p = UserShipmentsProvider(repo)..setUser(alice);
      await pumpEventQueue();
      p.setUser(bob); // Алисын хүсэлт дуусаагүй байхад
      await pumpEventQueue();

      repo.pending[1].complete(); // Бобынх эхэлж ирнэ
      await pumpEventQueue();
      repo.pending[0].complete(); // Алисынх хожуу ирнэ
      await pumpEventQueue();

      expect(p.shipments.map((s) => s.trackingCode), ['BOB22222']);
    });

    test('админд хэрэглэгчийн жагсаалт ачаалагдахгүй', () async {
      final p = UserShipmentsProvider(MemoryShipmentRepository())
        ..setUser(admin);
      expect(p.loading, isFalse);
    });
  });

  group('AdminShipmentsProvider', () {
    Future<AdminShipmentsProvider> loaded() async {
      final repo =
          MemoryShipmentRepository(
              owners: {1: ('Алис', '99112233'), 2: ('Бат', '88112233')},
            )
            ..seed(ownerId: 1, code: 'AAAA1111')
            ..seed(ownerId: 2, code: 'BBBB2222')
            ..seed(
              ownerId: 2,
              code: 'CCCC3333',
              status: ShipmentStatus.atWarehouse,
            );
      final p = AdminShipmentsProvider(repo)..setUser(admin);
      await pumpEventQueue();
      return p;
    }

    test('бүх ачаа, төлөв тус бүрийн тоо', () async {
      final p = await loaded();
      expect(p.total, 3);
      expect(p.counts[ShipmentStatus.registered], 2);
      expect(p.counts[ShipmentStatus.atWarehouse], 1);
      expect(p.counts[ShipmentStatus.delivered], 0);
    });

    test('төлвийн чип дахин дарвал шүүлт арилна; хайлттай хамт', () async {
      final p = await loaded();
      p.toggleStatus(ShipmentStatus.registered);
      expect(p.visible, hasLength(2));
      p.setQuery('8811');
      expect(p.visible.single.trackingCode, 'BBBB2222');
      p.toggleStatus(ShipmentStatus.registered);
      expect(p.filter.status, isNull);
      expect(p.visible, hasLength(2)); // Бобын хоёр ачаа
      p.clearFilters();
      expect(p.visible, hasLength(3));
    });

    test(
      'жинлэх, төлөв солих жагсаалтыг шинэчилнэ; дүрэм зөрчвөл алдаа',
      () async {
        final p = await loaded();
        final id = p.shipments
            .firstWhere((s) => s.trackingCode == 'CCCC3333')
            .id;

        await expectLater(
          p.changeStatus(id, ShipmentStatus.inTransit),
          throwsA(isA<RuleViolation>()), // жингүй
        );
        await p.setWeight(id, 2.5);
        expect(p.byId(id)!.priceMnt, 7500);
        await p.changeStatus(id, ShipmentStatus.inTransit);
        expect(p.byId(id)!.status, ShipmentStatus.inTransit);
        expect(p.counts[ShipmentStatus.inTransit], 1);
      },
    );

    test(
      'гарахад шүүлт, жагсаалт цэвэрлэгдэнэ; хэрэглэгчид ачаалагдахгүй',
      () async {
        final p = await loaded();
        p.setQuery('x');
        p.setUser(null);
        expect(p.shipments, isEmpty);
        expect(p.filter.isActive, isFalse);
        p.setUser(alice);
        expect(p.loading, isFalse);
      },
    );
  });

  group('ShipmentDetailProvider', () {
    test('өөр хүний ачааг id-аар нь харахгүй, админ харна', () async {
      final repo = MemoryShipmentRepository();
      final s = repo.seed(ownerId: 1, code: 'AAAA1111');

      final asBob = ShipmentDetailProvider(repo, user: bob, id: s.id);
      await asBob.load();
      expect(asBob.shipment, isNull);
      expect(asBob.error, 'Танд энэ үйлдлийн эрх байхгүй.');

      final asAdmin = ShipmentDetailProvider(repo, user: admin, id: s.id);
      await asAdmin.load();
      expect(asAdmin.shipment!.trackingCode, 'AAAA1111');
      expect(asAdmin.history.map((h) => h.status), [ShipmentStatus.registered]);
    });

    test('байхгүй ачаа', () async {
      final p = ShipmentDetailProvider(
        MemoryShipmentRepository(),
        user: alice,
        id: 42,
      );
      await p.load();
      expect(p.error, 'Ачаа олдсонгүй.');
      expect(p.loading, isFalse);
    });
  });
}
