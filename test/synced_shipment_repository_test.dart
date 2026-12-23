import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/core/errors.dart';
import 'package:silk_road/data/local/app_database.dart';
import 'package:silk_road/data/local/shipment_sync_store.dart';
import 'package:silk_road/data/remote/shipment_remote.dart';
import 'package:silk_road/data/repositories/shipment_repository.dart';
import 'package:silk_road/data/repositories/synced_shipment_repository.dart';
import 'package:silk_road/domain/models/app_user.dart';
import 'package:silk_road/domain/models/shipment_status.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fakes/fake_shipment_remote.dart';

/// Нэг утас: өөрийн SQLite, нийтийн «Firestore».
class _Device {
  _Device(this.db, this.remote)
    : repo = SyncedShipmentRepository(
        SqliteShipmentRepository(db),
        ShipmentSyncStore(db),
        remote,
      );

  final AppDatabase db;
  final FakeShipmentRemote remote;
  final SyncedShipmentRepository repo;

  /// Firebase-ээр нэвтэрсэн хэрэглэгчийн SQLite мөр (upsertUser-тэй адил).
  Future<AppUser> addUser(String name, String phone, UserRole role) async {
    final uid = 'uid-$phone';
    final id = await db.db.insert('users', {
      'name': name,
      'phone': phone,
      'password_hash': 'x',
      'salt': 'x',
      'role': role.dbValue,
      'created_at': DateTime(2026).toIso8601String(),
      'firebase_uid': uid,
    });
    return AppUser(
      id: id,
      name: name,
      phone: phone,
      role: role,
      createdAt: DateTime(2026),
      firebaseUid: uid,
    );
  }
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dir;
  late FakeShipmentRemote remote;
  late _Device phoneA; // Алисын утас
  late _Device phoneB; // Админы утас
  late AppUser alice;
  late AppUser admin;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('silk_road_sync');
    remote = FakeShipmentRemote(adminUids: {'uid-99000001'});
    phoneA = _Device(await AppDatabase.open(path: '${dir.path}/a.db'), remote);
    phoneB = _Device(await AppDatabase.open(path: '${dir.path}/b.db'), remote);
    alice = await phoneA.addUser('Алис', '99112233', UserRole.user);
    admin = await phoneB.addUser('Админ', '99000001', UserRole.admin);
  });

  tearDown(() async {
    await phoneA.db.close();
    await phoneB.db.close();
    dir.deleteSync(recursive: true);
  });

  Future<int> addAsAlice(String code) async {
    remote.currentUid = alice.firebaseUid;
    final s = await phoneA.repo.create(
      owner: alice,
      trackingCode: code,
      description: 'Гутал',
    );
    return s.id;
  }

  test('ачаа нэмэхэд SQLite ба Firestore хоёуланд хадгалагдана', () async {
    final id = await addAsAlice('yt2026120501cn');

    final doc = remote.docs['YT2026120501CN']!;
    expect(doc.ownerUid, alice.firebaseUid);
    expect(doc.ownerName, 'Алис');
    expect(doc.ownerPhone, '99112233');
    expect(doc.status, ShipmentStatus.registered);
    expect(doc.weightKg, isNull);
    expect(remote.histories['YT2026120501CN'], hasLength(1));

    expect((await phoneA.repo.findById(id))!.trackingCode, 'YT2026120501CN');
    expect(await ShipmentSyncStore(phoneA.db).isSynced(id), isTrue);
  });

  test(
    'өөр төхөөрөмжөөс бүртгэсэн трак код: татгалзаж, SQLite-д үлдэхгүй',
    () async {
      const bobUid = 'uid-88112233';
      remote.docs['AAAA1111'] = _remoteOf(bobUid, 'AAAA1111');

      await expectLater(addAsAlice('AAAA1111'), throwsA(isA<RuleViolation>()));
      remote.offline = true; // зөвхөн SQLite-ийг харах
      expect(await phoneA.repo.listByOwner(alice.id), isEmpty);
    },
  );

  test('админы утас бүх ачааг эзэмшигчийн нэртэй серверээс татна', () async {
    await addAsAlice('AAAA1111');
    await addAsAlice('BBBB2222');

    remote.currentUid = admin.firebaseUid;
    final list = await phoneB.repo.listAll(actor: admin);
    expect(
      list.map((s) => s.trackingCode),
      containsAll(['AAAA1111', 'BBBB2222']),
    );
    expect(list.first.ownerName, 'Алис');
    expect(list.first.ownerPhone, '99112233');
  });

  test('админы жин, төлөв хэрэглэгчийн утсанд түүхтэйгээ ирнэ', () async {
    final aliceId = await addAsAlice('AAAA1111');

    remote.currentUid = admin.firebaseUid;
    final id = (await phoneB.repo.listAll(actor: admin)).single.id;
    await phoneB.repo.changeStatus(
      actor: admin,
      id: id,
      to: ShipmentStatus.atWarehouse,
    );
    await phoneB.repo.setWeight(actor: admin, id: id, weightKg: 2.5);
    await phoneB.repo.changeStatus(
      actor: admin,
      id: id,
      to: ShipmentStatus.inTransit,
    );
    expect(remote.docs['AAAA1111']!.status, ShipmentStatus.inTransit);
    expect(remote.docs['AAAA1111']!.priceMnt, 7500);

    remote.currentUid = alice.firebaseUid;
    final mine = (await phoneA.repo.listByOwner(alice.id)).single;
    expect(mine.id, aliceId); // SQLite id хэвээр
    expect(mine.status, ShipmentStatus.inTransit);
    expect(mine.weightKg, 2.5);
    expect(mine.priceMnt, 7500);
    final history = await phoneA.repo.history(aliceId);
    expect(history.map((h) => h.status), [
      ShipmentStatus.registered,
      ShipmentStatus.atWarehouse,
      ShipmentStatus.inTransit,
    ]);
  });

  test('өөр утаснаас устгасан ачаа SQLite-аас арилна', () async {
    final id = await addAsAlice('AAAA1111');
    remote.currentUid = admin.firebaseUid;
    expect(await phoneB.repo.listAll(actor: admin), hasLength(1));

    remote.currentUid = alice.firebaseUid;
    await phoneA.repo.delete(actor: alice, id: id);
    expect(remote.docs, isEmpty);

    remote.currentUid = admin.firebaseUid;
    expect(await phoneB.repo.listAll(actor: admin), isEmpty);
  });

  test('интернетгүй үед SQLite-ийн хуулбар, сэргэхэд илгээнэ', () async {
    await addAsAlice('AAAA1111');

    remote.offline = true;
    final id = (await phoneA.repo.create(
      owner: alice,
      trackingCode: 'BBBB2222',
      description: 'Ном',
    )).id;
    expect(remote.docs.keys, ['AAAA1111']);
    expect(await phoneA.repo.listByOwner(alice.id), hasLength(2));
    expect(await ShipmentSyncStore(phoneA.db).isSynced(id), isFalse);

    remote.offline = false;
    await phoneA.repo.listByOwner(alice.id);
    expect(remote.docs.keys, containsAll(['AAAA1111', 'BBBB2222']));
    expect(await ShipmentSyncStore(phoneA.db).isSynced(id), isTrue);
  });

  test('Firebase-гүй нэвтэрсэн: шинэ ачаа дараа илгээгдэнэ, серверийнхийг засахгүй', () async {
    final synced = await addAsAlice('AAAA1111');

    remote.currentUid = null; // интернетгүй үед SQLite-аар нэвтэрсэн
    await phoneA.repo.create(
      owner: alice,
      trackingCode: 'BBBB2222',
      description: 'Ном',
    );
    await expectLater(
      phoneA.repo.updateDescription(actor: alice, id: synced, description: 'x'),
      throwsA(isA<RuleViolation>()),
    );
    await expectLater(
      phoneB.repo.listAll(actor: admin),
      completion(isEmpty), // админ ч SQLite-аа л харна
    );

    remote.currentUid = alice.firebaseUid;
    await phoneA.repo.listByOwner(alice.id);
    expect(remote.docs.keys, containsAll(['AAAA1111', 'BBBB2222']));
  });

  test('админ Firebase-гүйгээр жинлэх, төлөв солихгүй', () async {
    await addAsAlice('AAAA1111');
    remote.currentUid = admin.firebaseUid;
    final id = (await phoneB.repo.listAll(actor: admin)).single.id;

    remote.currentUid = null;
    await expectLater(
      phoneB.repo.changeStatus(
        actor: admin,
        id: id,
        to: ShipmentStatus.atWarehouse,
      ),
      throwsA(isA<RuleViolation>()),
    );
    expect(remote.docs['AAAA1111']!.status, ShipmentStatus.registered);
  });

  test('сервер (Rules) татгалзвал SQLite серверийн утгаар сэргэнэ', () async {
    final id = await addAsAlice('AAAA1111');
    remote.denyWrites = true;

    await expectLater(
      phoneA.repo.updateDescription(actor: alice, id: id, description: 'Шинэ'),
      throwsA(isA<PermissionDenied>()),
    );
    expect((await phoneA.repo.findById(id))!.description, 'Гутал');

    await expectLater(
      phoneA.repo.delete(actor: alice, id: id),
      throwsA(isA<PermissionDenied>()),
    );
    expect(await phoneA.repo.findById(id), isNotNull);
  });

  test(
    'сервер ажиллахгүй үед жагсаалт алдаа биш, хуулбараа харуулна',
    () async {
      await addAsAlice('AAAA1111');
      remote.currentUid = admin.firebaseUid;
      await phoneB.repo.listAll(actor: admin);

      remote.offline = true;
      expect(await phoneB.repo.listAll(actor: admin), hasLength(1));
    },
  );
}

RemoteShipment _remoteOf(String uid, String code) => RemoteShipment(
  trackingCode: code,
  ownerUid: uid,
  ownerName: 'Бат',
  ownerPhone: '88112233',
  description: 'Бусдын ачаа',
  status: ShipmentStatus.registered,
  createdAt: DateTime(2026, 12, 1),
  updatedAt: DateTime(2026, 12, 1),
);
