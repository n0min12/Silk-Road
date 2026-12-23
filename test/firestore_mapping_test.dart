import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/data/remote/firestore_shipment_remote.dart';
import 'package:silk_road/data/remote/shipment_remote.dart';
import 'package:silk_road/domain/models/shipment_status.dart';

void main() {
  final s = RemoteShipment(
    trackingCode: 'YT2026120501CN',
    ownerUid: 'uid-1',
    ownerName: 'Бат-Эрдэнэ',
    ownerPhone: '99112233',
    description: 'Гутал',
    status: ShipmentStatus.registered,
    createdAt: DateTime(2026, 12, 18, 9, 30),
    updatedAt: DateTime(2026, 12, 18, 9, 30),
  );

  test('шинэ ачааны баримт Rules-ийн нөхцөлийг хангана', () {
    final m = FirestoreShipmentRemote.toMap(s);
    // firestore.rules: trackingCode == doc id, status 'registered',
    // weightKg/priceMnt талбар байгаа бөгөөд null.
    expect(m['trackingCode'], 'YT2026120501CN');
    expect(m['ownerUid'], 'uid-1');
    expect(m['status'], 'registered');
    expect(m.containsKey('weightKg') && m['weightKg'] == null, isTrue);
    expect(m.containsKey('priceMnt') && m['priceMnt'] == null, isTrue);
    expect(m['createdAt'], isA<Timestamp>());
  });

  test('баримт → модель (жин бүхэл тоо байсан ч double)', () {
    final m = FirestoreShipmentRemote.toMap(s)
      ..['status'] = 'in_transit'
      ..['weightKg'] = 3
      ..['priceMnt'] = 9000;
    final back = FirestoreShipmentRemote.fromMap(m);
    expect(back.trackingCode, s.trackingCode);
    expect(back.status, ShipmentStatus.inTransit);
    expect(back.weightKg, 3.0);
    expect(back.priceMnt, 9000);
    expect(back.createdAt, s.createdAt);
  });
}
