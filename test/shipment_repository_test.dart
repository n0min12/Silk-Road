import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/core/errors.dart';
import 'package:silk_road/data/local/app_database.dart';
import 'package:silk_road/data/repositories/shipment_repository.dart';
import 'package:silk_road/domain/models/app_user.dart';
import 'package:silk_road/domain/models/shipment_status.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase database;
  late SqliteShipmentRepository repo;
  late AppUser alice;
  late AppUser bob;
  late AppUser admin;

  Future<AppUser> addUser(String name, String phone, UserRole role) async {
    final id = await database.db.insert('users', {
      'name': name,
      'phone': phone,
      'password_hash': 'x',
      'salt': 'x',
      'role': role.dbValue,
      'created_at': DateTime(2026).toIso8601String(),
    });
    return AppUser(
      id: id,
      name: name,
      phone: phone,
      role: role,
      createdAt: DateTime(2026),
    );
  }

  setUp(() async {
    database = await AppDatabase.open(path: inMemoryDatabasePath);
    repo = SqliteShipmentRepository(database);
    alice = await addUser('Алис', '99112233', UserRole.user);
    bob = await addUser('Бат', '88112233', UserRole.user);
    admin = await addUser('Админ2', '99000001', UserRole.admin);
  });

  tearDown(() => database.close());

  Future<void> setStatus(int id, ShipmentStatus status) => database.db.update(
    'shipments',
    {'status': status.dbValue},
    where: 'id = ?',
    whereArgs: [id],
  );

  test('ачаа нэмэхэд «Бүртгүүлсэн», жингүй, түүхтэй үүснэ', () async {
    final s = await repo.create(
      owner: alice,
      trackingCode: ' yt2026120501cn ',
      description: ' Гутал, 2 хос ',
    );

    expect(s.trackingCode, 'YT2026120501CN');
    expect(s.description, 'Гутал, 2 хос');
    expect(s.status, ShipmentStatus.registered);
    expect(s.weightKg, isNull);
    expect(s.priceMnt, isNull);

    final history = await repo.history(s.id);
    expect(history.map((h) => h.status), [ShipmentStatus.registered]);
  });

  test('давхар трак кодонд RuleViolation, түүх үлдэхгүй', () async {
    await repo.create(
      owner: alice,
      trackingCode: 'YT2026120501CN',
      description: 'Гутал',
    );
    await expectLater(
      repo.create(
        owner: bob,
        trackingCode: 'yt2026120501cn',
        description: 'Ном',
      ),
      throwsA(isA<RuleViolation>()),
    );
    final rows = await database.db.query('status_history');
    expect(rows, hasLength(1));
  });

  test('админ ачаа нэмэхгүй', () {
    expect(
      repo.create(owner: admin, trackingCode: 'AB123456', description: 'x'),
      throwsA(isA<PermissionDenied>()),
    );
  });

  test('жагсаалтад зөвхөн өөрийн ачаа, шинэ нь эхэндээ', () async {
    var t = DateTime(2026, 12, 1);
    repo = SqliteShipmentRepository(
      database,
      clock: () => t = t.add(const Duration(hours: 1)),
    );
    await repo.create(owner: alice, trackingCode: 'AAAA1111', description: '1');
    await repo.create(owner: bob, trackingCode: 'BBBB2222', description: '2');
    await repo.create(owner: alice, trackingCode: 'CCCC3333', description: '3');

    final list = await repo.listByOwner(alice.id);
    expect(list.map((s) => s.trackingCode), ['CCCC3333', 'AAAA1111']);
  });

  group('засах', () {
    test('эзэмшигч «Бүртгүүлсэн» төлөвт тайлбараа засна', () async {
      final s = await repo.create(
        owner: alice,
        trackingCode: 'AAAA1111',
        description: 'Хуучин',
      );
      final updated = await repo.updateDescription(
        actor: alice,
        id: s.id,
        description: ' Шинэ ',
      );
      expect(updated.description, 'Шинэ');
      expect((await repo.findById(s.id))!.description, 'Шинэ');
    });

    test('өөр хүний ачааг засахгүй', () async {
      final s = await repo.create(
        owner: alice,
        trackingCode: 'AAAA1111',
        description: 'x',
      );
      expect(
        repo.updateDescription(actor: bob, id: s.id, description: 'y'),
        throwsA(isA<PermissionDenied>()),
      );
      expect(
        repo.updateDescription(actor: admin, id: s.id, description: 'y'),
        throwsA(isA<PermissionDenied>()),
      );
    });

    test('«Агуулахад ирсэн» болсон ачааг засахгүй', () async {
      final s = await repo.create(
        owner: alice,
        trackingCode: 'AAAA1111',
        description: 'x',
      );
      await setStatus(s.id, ShipmentStatus.atWarehouse);
      expect(
        repo.updateDescription(actor: alice, id: s.id, description: 'y'),
        throwsA(isA<RuleViolation>()),
      );
    });
  });

  group('устгах', () {
    test('эзэмшигч «Бүртгүүлсэн» ачаагаа түүхтэй нь устгана', () async {
      final s = await repo.create(
        owner: alice,
        trackingCode: 'AAAA1111',
        description: 'x',
      );
      await repo.delete(actor: alice, id: s.id);

      expect(await repo.findById(s.id), isNull);
      expect(await repo.history(s.id), isEmpty);
    });

    test('өөр хүн, админ, эсвэл явж буй ачааг устгахгүй', () async {
      final s = await repo.create(
        owner: alice,
        trackingCode: 'AAAA1111',
        description: 'x',
      );
      await expectLater(
        repo.delete(actor: bob, id: s.id),
        throwsA(isA<PermissionDenied>()),
      );
      await expectLater(
        repo.delete(actor: admin, id: s.id),
        throwsA(isA<PermissionDenied>()),
      );
      await setStatus(s.id, ShipmentStatus.inTransit);
      await expectLater(
        repo.delete(actor: alice, id: s.id),
        throwsA(isA<RuleViolation>()),
      );
      expect(await repo.findById(s.id), isNotNull);
    });

    test('байхгүй ачаа', () {
      expect(repo.delete(actor: alice, id: 999), throwsA(isA<RuleViolation>()));
    });
  });

  group('админ: жагсаалт', () {
    test('бүх ачаа эзэмшигчийн нэр, утастай, шинэ нь эхэндээ', () async {
      var t = DateTime(2026, 12, 1);
      repo = SqliteShipmentRepository(
        database,
        clock: () => t = t.add(const Duration(hours: 1)),
      );
      await repo.create(
        owner: alice,
        trackingCode: 'AAAA1111',
        description: '1',
      );
      await repo.create(owner: bob, trackingCode: 'BBBB2222', description: '2');

      final list = await repo.listAll(actor: admin);
      expect(list.map((s) => s.trackingCode), ['BBBB2222', 'AAAA1111']);
      expect(list.first.ownerName, 'Бат');
      expect(list.first.ownerPhone, '88112233');
    });

    test('энгийн хэрэглэгч бүх ачааг харахгүй', () {
      expect(repo.listAll(actor: alice), throwsA(isA<PermissionDenied>()));
    });

    test('findById эзэмшигчийн мэдээлэлтэй', () async {
      final s = await repo.create(
        owner: alice,
        trackingCode: 'AAAA1111',
        description: 'x',
      );
      final found = await repo.findById(s.id);
      expect(found!.ownerName, 'Алис');
      expect(found.ownerPhone, '99112233');
    });
  });

  group('админ: жин ба үнэ', () {
    late int id;

    setUp(() async {
      id = (await repo.create(
        owner: alice,
        trackingCode: 'AAAA1111',
        description: 'x',
      )).id;
    });

    test('«Агуулахад ирсэн» төлөвт жин хадгалж, үнийг тооцно', () async {
      await setStatus(id, ShipmentStatus.atWarehouse);

      final s = await repo.setWeight(actor: admin, id: id, weightKg: 2.5);
      expect(s.weightKg, 2.5);
      expect(s.priceMnt, 7500); // 2.5 × 3000

      // Дахин жинлэж болно; доод үнэ 3000₮.
      final light = await repo.setWeight(actor: admin, id: id, weightKg: 0.3);
      expect(light.priceMnt, 3000);
      final stored = await repo.findById(id);
      expect(stored!.weightKg, 0.3);
      expect(stored.priceMnt, 3000);
    });

    test('өөр төлөвт жинлэхгүй', () async {
      await expectLater(
        repo.setWeight(actor: admin, id: id, weightKg: 2),
        throwsA(isA<RuleViolation>()),
      );
      await setStatus(id, ShipmentStatus.inTransit);
      await expectLater(
        repo.setWeight(actor: admin, id: id, weightKg: 2),
        throwsA(isA<RuleViolation>()),
      );
    });

    test('буруу жин, хэрэглэгчийн эрх', () async {
      await setStatus(id, ShipmentStatus.atWarehouse);
      for (final kg in [0.0, -1.0, 1000.5]) {
        await expectLater(
          repo.setWeight(actor: admin, id: id, weightKg: kg),
          throwsA(isA<RuleViolation>()),
        );
      }
      await expectLater(
        repo.setWeight(actor: alice, id: id, weightKg: 2),
        throwsA(isA<PermissionDenied>()),
      );
      expect((await repo.findById(id))!.weightKg, isNull);
    });
  });

  group('админ: төлөв солих', () {
    late int id;

    setUp(() async {
      id = (await repo.create(
        owner: alice,
        trackingCode: 'AAAA1111',
        description: 'x',
      )).id;
    });

    test('бүтэн замнал: алхам бүр түүхэнд бичигдэнэ', () async {
      await repo.changeStatus(
        actor: admin,
        id: id,
        to: ShipmentStatus.atWarehouse,
      );
      await repo.setWeight(actor: admin, id: id, weightKg: 1.2);
      for (final to in [
        ShipmentStatus.inTransit,
        ShipmentStatus.arrivedUb,
        ShipmentStatus.delivered,
      ]) {
        final s = await repo.changeStatus(actor: admin, id: id, to: to);
        expect(s.status, to);
      }

      final history = await repo.history(id);
      expect(history.map((h) => h.status), ShipmentStatus.values);
      expect((await repo.findById(id))!.priceMnt, 3600);
    });

    test('төлөв алгасахгүй, давхар дарахад хоёр дахь нь татгалзана', () async {
      await expectLater(
        repo.changeStatus(actor: admin, id: id, to: ShipmentStatus.inTransit),
        throwsA(isA<RuleViolation>()),
      );
      await repo.changeStatus(
        actor: admin,
        id: id,
        to: ShipmentStatus.atWarehouse,
      );
      await expectLater(
        repo.changeStatus(actor: admin, id: id, to: ShipmentStatus.atWarehouse),
        throwsA(isA<RuleViolation>()),
      );
      expect(await repo.history(id), hasLength(2));
    });

    test('жингүй ачаа «Тээвэрлэж байна» болохгүй', () async {
      await setStatus(id, ShipmentStatus.atWarehouse);
      await expectLater(
        repo.changeStatus(actor: admin, id: id, to: ShipmentStatus.inTransit),
        throwsA(isA<RuleViolation>()),
      );
      expect((await repo.findById(id))!.status, ShipmentStatus.atWarehouse);
    });

    test('хэрэглэгч төлөв солихгүй', () {
      expect(
        repo.changeStatus(actor: alice, id: id, to: ShipmentStatus.atWarehouse),
        throwsA(isA<PermissionDenied>()),
      );
    });
  });
}
