import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/models/shipment_status.dart';
import 'shipment_remote.dart';

/// Cloud Firestore дээрх ачаа. Бүтэц ба Rules: lib/doc/schema.md, firestore.rules.
///
/// ```
/// shipments/{trackingCode}
///     ownerUid, ownerName, ownerPhone, trackingCode, description,
///     weightKg, priceMnt, status, createdAt, updatedAt
/// shipments/{trackingCode}/history/{autoId}
///     status, changedAt
/// ```
class FirestoreShipmentRemote implements ShipmentRemote {
  FirestoreShipmentRemote(
    this._firestore,
    this._auth, {
    this.timeout = const Duration(seconds: 10),
  });

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  /// Интернет муу үед UI удаан хүлээхгүй. Бичих хүсэлт хугацаа хэтэрсэн ч
  /// SDK-ийн дараалалд үлдэж, холболт сэргэхэд илгээгдэнэ.
  final Duration timeout;

  CollectionReference<Map<String, dynamic>> get _shipments =>
      _firestore.collection('shipments');

  DocumentReference<Map<String, dynamic>> _doc(String code) =>
      _shipments.doc(code);

  CollectionReference<Map<String, dynamic>> _history(String code) =>
      _doc(code).collection('history');

  /// Кэшээс биш, заавал серверээс уншина: кэш дутуу байж болох тул
  /// түүгээр «сервер дээр устсан» гэж дүгнэвэл төхөөрөмжийн өгөгдөл устна.
  static const _server = GetOptions(source: Source.server);

  @override
  String? get currentUid => _auth.currentUser?.uid;

  @override
  Future<List<RemoteShipment>> listByOwner(String ownerUid) => _guard(() async {
    // Rules: хэрэглэгч зөвхөн ownerUid == өөрийн uid нөхцөлтэй асуулга хийнэ.
    final snap = await _shipments
        .where('ownerUid', isEqualTo: ownerUid)
        .get(_server);
    return snap.docs.map((d) => fromMap(d.data())).toList();
  });

  @override
  Future<List<RemoteShipment>> listAll() => _guard(() async {
    final snap = await _shipments.get(_server);
    return snap.docs.map((d) => fromMap(d.data())).toList();
  });

  @override
  Future<RemoteShipment?> find(String code) => _guard(() async {
    final snap = await _doc(code).get(_server);
    return snap.exists ? fromMap(snap.data()!) : null;
  });

  @override
  Future<List<RemoteHistory>> history(String code) => _guard(() async {
    final snap = await _history(code).get(_server);
    final list = snap.docs.map((d) => historyFromMap(d.data())).toList()
      ..sort((a, b) => a.changedAt.compareTo(b.changedAt));
    return list;
  });

  @override
  Future<void> create(RemoteShipment s) => _guard(() {
    final batch = _firestore.batch()
      ..set(_doc(s.trackingCode), toMap(s))
      ..set(_history(s.trackingCode).doc(), {
        'status': ShipmentStatus.registered.dbValue,
        'changedAt': Timestamp.fromDate(s.createdAt),
      });
    return batch.commit();
  });

  @override
  Future<void> updateDescription(
    String code,
    String description,
    DateTime at,
  ) => _guard(
    () => _doc(
      code,
    ).update({'description': description, 'updatedAt': Timestamp.fromDate(at)}),
  );

  @override
  Future<void> delete(String code) => _guard(() async {
    // Firestore дэд коллекцийг автоматаар устгадаггүй тул түүхийг хамт.
    final history = await _history(code).get(_server);
    final batch = _firestore.batch();
    for (final d in history.docs) {
      batch.delete(d.reference);
    }
    batch.delete(_doc(code));
    await batch.commit();
  });

  @override
  Future<void> setWeight(
    String code,
    double weightKg,
    int priceMnt,
    DateTime at,
  ) => _guard(
    () => _doc(code).update({
      'weightKg': weightKg,
      'priceMnt': priceMnt,
      'updatedAt': Timestamp.fromDate(at),
    }),
  );

  @override
  Future<void> changeStatus(String code, ShipmentStatus to, DateTime at) =>
      _guard(() {
        final batch = _firestore.batch()
          ..update(_doc(code), {
            'status': to.dbValue,
            'updatedAt': Timestamp.fromDate(at),
          })
          ..set(_history(code).doc(), {
            'status': to.dbValue,
            'changedAt': Timestamp.fromDate(at),
          });
        return batch.commit();
      });

  /// Firestore-ын алдааг [RemoteException] болгоно.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(timeout);
    } on TimeoutException {
      throw const RemoteUnavailable('timeout');
    } on FirebaseException catch (e) {
      throw switch (e.code) {
        'permission-denied' || 'not-found' => RemoteDenied(e.code),
        _ => RemoteUnavailable(e.code),
      };
    }
  }

  // ---- Хөрвүүлэлт (цэвэр функц, unit тесттэй) ----

  static Map<String, Object?> toMap(RemoteShipment s) => {
    'ownerUid': s.ownerUid,
    'ownerName': s.ownerName,
    'ownerPhone': s.ownerPhone,
    'trackingCode': s.trackingCode,
    'description': s.description,
    // Rules: шинэ ачаанд weightKg, priceMnt талбар `null` утгатай байх ёстой.
    'weightKg': s.weightKg,
    'priceMnt': s.priceMnt,
    'status': s.status.dbValue,
    'createdAt': Timestamp.fromDate(s.createdAt),
    'updatedAt': Timestamp.fromDate(s.updatedAt),
  };

  static RemoteShipment fromMap(Map<String, dynamic> m) => RemoteShipment(
    trackingCode: m['trackingCode'] as String,
    ownerUid: m['ownerUid'] as String,
    ownerName: m['ownerName'] as String? ?? '',
    ownerPhone: m['ownerPhone'] as String? ?? '',
    description: m['description'] as String? ?? '',
    status: ShipmentStatus.fromDb(m['status'] as String),
    weightKg: (m['weightKg'] as num?)?.toDouble(),
    priceMnt: (m['priceMnt'] as num?)?.toInt(),
    createdAt: _date(m['createdAt']),
    updatedAt: _date(m['updatedAt']),
  );

  static RemoteHistory historyFromMap(Map<String, dynamic> m) => RemoteHistory(
    ShipmentStatus.fromDb(m['status'] as String),
    _date(m['changedAt']),
  );

  static DateTime _date(Object? v) =>
      v is Timestamp ? v.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
}
