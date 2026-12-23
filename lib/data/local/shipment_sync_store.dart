import 'package:sqflite/sqflite.dart';

import '../../domain/models/app_user.dart';
import '../../domain/models/shipment_status.dart';
import '../remote/shipment_remote.dart';
import 'app_database.dart';

/// Төхөөрөмж дээрх ачааны мөр ба синкийн төлөв.
typedef LocalShipmentRow = ({
  int id,
  int ownerId,
  String code,
  ShipmentStatus status,
  bool synced,
});

/// Серверээс ирсэн ачааг SQLite-д буулгах, синкийн тэмдэглэгээ.
///
/// Дүрэм, эрхийг шалгахгүй: сервер (Security Rules) аль хэдийн шалгасан
/// өгөгдлийг л энд бичнэ.
class ShipmentSyncStore {
  ShipmentSyncStore(this._database);

  final AppDatabase _database;

  Database get _db => _database.db;

  Future<String?> firebaseUidOf(int userId) async {
    final rows = await _db.query(
      'users',
      columns: ['firebase_uid'],
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['firebase_uid'] as String?;
  }

  Future<List<LocalShipmentRow>> rows({int? ownerId}) async {
    final rows = await _db.query(
      'shipments',
      columns: ['id', 'owner_id', 'tracking_code', 'status', 'synced'],
      where: ownerId == null ? null : 'owner_id = ?',
      whereArgs: ownerId == null ? null : [ownerId],
    );
    return [
      for (final r in rows)
        (
          id: r['id'] as int,
          ownerId: r['owner_id'] as int,
          code: r['tracking_code'] as String,
          status: ShipmentStatus.fromDb(r['status'] as String),
          synced: r['synced'] == 1,
        ),
    ];
  }

  Future<bool> isSynced(int id) async {
    final rows = await _db.query(
      'shipments',
      columns: ['synced'],
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isNotEmpty && rows.first['synced'] == 1;
  }

  Future<void> setSynced(int id, bool synced) => _db.update(
    'shipments',
    {'synced': synced ? 1 : 0},
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<void> deleteById(int id) =>
      _db.delete('shipments', where: 'id = ?', whereArgs: [id]);

  /// Серверийн жагсаалтыг SQLite-д буулгана (нэг transaction).
  ///
  /// - Сервер дээрх ачаа бүрийг трак кодоор нь нэмэх/шинэчлэх (synced = 1).
  /// - [scopeOwnerId]-ийн (null бол бүх) ачаанаас сервер дээр байхгүй нь:
  ///   synced = 1 бол өөр төхөөрөмжөөс устгагдсан → устгана;
  ///   synced = 0 бол хараахан илгээгдээгүй → үлдээж, буцаана (upload хийнэ).
  Future<List<LocalShipmentRow>> applyServerList(
    List<RemoteShipment> remote, {
    int? scopeOwnerId,
  }) {
    return _db.transaction((txn) async {
      for (final r in remote) {
        await _upsert(txn, r);
      }
      final codes = {for (final r in remote) r.trackingCode};
      final pending = <LocalShipmentRow>[];
      final local = await txn.query(
        'shipments',
        columns: ['id', 'owner_id', 'tracking_code', 'status', 'synced'],
        where: scopeOwnerId == null ? null : 'owner_id = ?',
        whereArgs: scopeOwnerId == null ? null : [scopeOwnerId],
      );
      for (final row in local) {
        if (codes.contains(row['tracking_code'])) continue;
        final id = row['id'] as int;
        if (row['synced'] == 1) {
          await txn.delete('shipments', where: 'id = ?', whereArgs: [id]);
        } else {
          pending.add((
            id: id,
            ownerId: row['owner_id'] as int,
            code: row['tracking_code'] as String,
            status: ShipmentStatus.fromDb(row['status'] as String),
            synced: false,
          ));
        }
      }
      return pending;
    });
  }

  /// Нэг ачааг серверийн утгаар сэргээнэ.
  Future<void> applyServerOne(RemoteShipment r) =>
      _db.transaction((txn) => _upsert(txn, r));

  /// Төлвийн түүхийг серверийнхээр солино.
  Future<void> replaceHistory(int shipmentId, List<RemoteHistory> history) {
    return _db.transaction((txn) async {
      await txn.delete(
        'status_history',
        where: 'shipment_id = ?',
        whereArgs: [shipmentId],
      );
      for (final h in history) {
        await txn.insert('status_history', {
          'shipment_id': shipmentId,
          'status': h.status.dbValue,
          'changed_at': h.changedAt.toIso8601String(),
        });
      }
    });
  }

  static Future<void> _upsert(Transaction txn, RemoteShipment r) async {
    final ownerId = await _ownerId(txn, r);
    final values = {
      'owner_id': ownerId,
      'description': r.description,
      'weight_kg': r.weightKg,
      'price_mnt': r.priceMnt,
      'status': r.status.dbValue,
      'created_at': r.createdAt.toIso8601String(),
      'updated_at': r.updatedAt.toIso8601String(),
      'synced': 1,
    };
    // Трак кодоор: орон нутгийн id хэвээр үлдэнэ (дэлгэцийн URL, түүх).
    final changed = await txn.update(
      'shipments',
      values,
      where: 'tracking_code = ?',
      whereArgs: [r.trackingCode],
    );
    if (changed == 0) {
      final id = await txn.insert('shipments', {
        ...values,
        'tracking_code': r.trackingCode,
      });
      // Түүх серверээс дэлгэрэнгүй нээхэд ирнэ; тэр хүртэл одоогийн төлөв.
      await txn.insert('status_history', {
        'shipment_id': id,
        'status': r.status.dbValue,
        'changed_at': r.updatedAt.toIso8601String(),
      });
    }
  }

  /// Эзэмшигчийн SQLite id: uid-аар, эсвэл утсаар (uid-ийг нь нөхнө).
  /// Огт байхгүй бол (админы төхөөрөмж) нэр, утастай мөр нэмнэ. Нууц үгийн
  /// hash хоосон тул тэр мөрөөр интернетгүй нэвтрэх боломжгүй; тухайн хүн
  /// Firebase-ээр нэвтэрмэгц `upsertUser` бүрэн мөр болгоно.
  static Future<int> _ownerId(Transaction txn, RemoteShipment r) async {
    final byUid = await txn.query(
      'users',
      columns: ['id'],
      where: 'firebase_uid = ?',
      whereArgs: [r.ownerUid],
      limit: 1,
    );
    if (byUid.isNotEmpty) return byUid.first['id'] as int;

    final byPhone = await txn.query(
      'users',
      columns: ['id'],
      where: 'phone = ?',
      whereArgs: [r.ownerPhone],
      limit: 1,
    );
    if (byPhone.isNotEmpty) {
      final id = byPhone.first['id'] as int;
      await txn.update(
        'users',
        {'firebase_uid': r.ownerUid},
        where: 'id = ?',
        whereArgs: [id],
      );
      return id;
    }

    return txn.insert('users', {
      'name': r.ownerName,
      'phone': r.ownerPhone,
      'password_hash': '',
      'salt': '',
      'role': UserRole.user.dbValue,
      'created_at': r.createdAt.toIso8601String(),
      'firebase_uid': r.ownerUid,
    });
  }
}
