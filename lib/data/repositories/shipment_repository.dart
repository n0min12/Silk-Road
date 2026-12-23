import 'package:sqflite/sqflite.dart';

import '../../core/errors.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/shipment.dart';
import '../../domain/models/shipment_status.dart';
import '../../domain/models/status_history.dart';
import '../../domain/permissions.dart';
import '../../domain/pricing.dart';
import '../../domain/shipment_rules.dart';
import '../local/app_database.dart';

/// Ачааны өгөгдлийн давхарга. Эрх ([Permissions]) ба дүрмийг
/// ([ShipmentRules]) энд дахин шалгана: UI-г тойрсон дуудлага ч зөрчихгүй.
abstract interface class ShipmentRepository {
  /// Хэрэглэгчийн ачаа, шинэ нь эхэндээ.
  Future<List<Shipment>> listByOwner(int ownerId);

  Future<Shipment?> findById(int id);

  /// Төлвийн түүх, хуучнаас нь шинэ рүү.
  Future<List<StatusHistory>> history(int shipmentId);

  /// «Бүртгүүлсэн» төлөвтэй, жингүй ачаа үүсгэж, түүхэнд бичнэ.
  /// Трак код давхардвал [RuleViolation].
  Future<Shipment> create({
    required AppUser owner,
    required String trackingCode,
    required String description,
  });

  /// Зөвхөн эзэмшигч, «Бүртгүүлсэн» төлөвт тайлбарыг засна.
  Future<Shipment> updateDescription({
    required AppUser actor,
    required int id,
    required String description,
  });

  /// Зөвхөн эзэмшигч, «Бүртгүүлсэн» төлөвт устгана (түүх CASCADE-аар).
  Future<void> delete({required AppUser actor, required int id});

  // ---- Админ ----

  /// Бүх ачаа эзэмшигчийн нэр, утастайгаа, шинэ нь эхэндээ. Зөвхөн админ.
  Future<List<Shipment>> listAll({required AppUser actor});

  /// Жинг хадгалж, үнийг [Pricing]-ээр тооцно. Зөвхөн админ,
  /// зөвхөн «Агуулахад ирсэн» төлөвт (дахин жинлэж болно).
  Future<Shipment> setWeight({
    required AppUser actor,
    required int id,
    required double weightKg,
  });

  /// Төлвийг [to] болгож, түүхэнд бичнэ. Зөвхөн админ, зөвхөн нэг алхам урагш.
  ///
  /// [to]-г дамжуулдаг нь: товчийг хоёр дарвал хоёр дахь нь «аль хэдийн
  /// шилжсэн» гэж татгалзагдана, төлөв алгасахгүй.
  Future<Shipment> changeStatus({
    required AppUser actor,
    required int id,
    required ShipmentStatus to,
  });
}

class SqliteShipmentRepository implements ShipmentRepository {
  SqliteShipmentRepository(this._database, {DateTime Function()? clock})
    : _now = clock ?? DateTime.now;

  final AppDatabase _database;
  final DateTime Function() _now;

  Database get _db => _database.db;

  /// Ачаа + эзэмшигчийн нэр, утас ([Shipment.ownerName], [Shipment.ownerPhone]).
  static const _selectWithOwner = '''
    SELECT s.*, u.name AS owner_name, u.phone AS owner_phone
    FROM shipments s
    JOIN users u ON u.id = s.owner_id''';

  /// Трак кодыг том үсгээр хадгална (firestore.rules: ^[A-Z0-9]{8,20}$).
  static String normalizeCode(String code) => code.trim().toUpperCase();

  @override
  Future<List<Shipment>> listByOwner(int ownerId) async {
    final rows = await _db.query(
      'shipments',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Shipment.fromMap).toList();
  }

  @override
  Future<Shipment?> findById(int id) => _find(_db, id);

  static Future<Shipment?> _find(DatabaseExecutor db, int id) async {
    final rows = await db.rawQuery('$_selectWithOwner WHERE s.id = ? LIMIT 1', [
      id,
    ]);
    return rows.isEmpty ? null : Shipment.fromMap(rows.first);
  }

  @override
  Future<List<StatusHistory>> history(int shipmentId) async {
    final rows = await _db.query(
      'status_history',
      where: 'shipment_id = ?',
      whereArgs: [shipmentId],
      orderBy: 'changed_at ASC, id ASC',
    );
    return rows.map(StatusHistory.fromMap).toList();
  }

  @override
  Future<Shipment> create({
    required AppUser owner,
    required String trackingCode,
    required String description,
  }) async {
    if (!Permissions.canCreate(owner)) throw const PermissionDenied();
    final now = _now();
    final code = normalizeCode(trackingCode);
    try {
      // Ачаа ба анхны түүх хамт бичигдэнэ, эсвэл аль нь ч бичигдэхгүй.
      return await _db.transaction((txn) async {
        final id = await txn.insert('shipments', {
          'owner_id': owner.id,
          'tracking_code': code,
          'description': description.trim(),
          'status': ShipmentStatus.registered.dbValue,
          'created_at': now.toIso8601String(),
          'updated_at': now.toIso8601String(),
        });
        await txn.insert('status_history', {
          'shipment_id': id,
          'status': ShipmentStatus.registered.dbValue,
          'changed_at': now.toIso8601String(),
        });
        return Shipment(
          id: id,
          ownerId: owner.id,
          trackingCode: code,
          description: description.trim(),
          status: ShipmentStatus.registered,
          createdAt: now,
          updatedAt: now,
        );
      });
    } on DatabaseException catch (e) {
      // `shipments.tracking_code` UNIQUE.
      if (e.isUniqueConstraintError()) {
        throw const RuleViolation('Энэ трак код бүртгэлтэй байна.');
      }
      rethrow;
    }
  }

  @override
  Future<Shipment> updateDescription({
    required AppUser actor,
    required int id,
    required String description,
  }) {
    return _db.transaction((txn) async {
      final s = await _modifiable(txn, actor, id);
      final updated = s.copyWith(
        description: description.trim(),
        updatedAt: _now(),
      );
      await txn.update(
        'shipments',
        {
          'description': updated.description,
          'updated_at': updated.updatedAt.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      return updated;
    });
  }

  @override
  Future<void> delete({required AppUser actor, required int id}) {
    return _db.transaction((txn) async {
      await _modifiable(txn, actor, id);
      await txn.delete('shipments', where: 'id = ?', whereArgs: [id]);
    });
  }

  @override
  Future<List<Shipment>> listAll({required AppUser actor}) async {
    if (!Permissions.canManage(actor)) throw const PermissionDenied();
    final rows = await _db.rawQuery(
      '$_selectWithOwner ORDER BY s.created_at DESC, s.id DESC',
    );
    return rows.map(Shipment.fromMap).toList();
  }

  @override
  Future<Shipment> setWeight({
    required AppUser actor,
    required int id,
    required double weightKg,
  }) async {
    if (!Permissions.canManage(actor)) throw const PermissionDenied();
    return _db.transaction((txn) async {
      final s = await _require(txn, id);
      ShipmentRules.ensureWeighable(s, weightKg);
      final updated = s.copyWith(
        weightKg: weightKg,
        priceMnt: Pricing.priceFor(weightKg),
        updatedAt: _now(),
      );
      await txn.update(
        'shipments',
        {
          'weight_kg': updated.weightKg,
          'price_mnt': updated.priceMnt,
          'updated_at': updated.updatedAt.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      return updated;
    });
  }

  @override
  Future<Shipment> changeStatus({
    required AppUser actor,
    required int id,
    required ShipmentStatus to,
  }) async {
    if (!Permissions.canManage(actor)) throw const PermissionDenied();
    // Төлөв ба түүх хамт бичигдэнэ, эсвэл аль нь ч бичигдэхгүй.
    return _db.transaction((txn) async {
      final s = await _require(txn, id);
      ShipmentRules.ensureTransition(s, to);
      final updated = s.copyWith(status: to, updatedAt: _now());
      final at = updated.updatedAt.toIso8601String();
      await txn.update(
        'shipments',
        {'status': to.dbValue, 'updated_at': at},
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.insert('status_history', {
        'shipment_id': id,
        'status': to.dbValue,
        'changed_at': at,
      });
      return updated;
    });
  }

  static Future<Shipment> _require(DatabaseExecutor db, int id) async =>
      await _find(db, id) ?? (throw const RuleViolation('Ачаа олдсонгүй.'));

  /// Ачаа байгаа, эзэмшигч нь [actor], төлөв нь «Бүртгүүлсэн» эсэхийг шалгана.
  static Future<Shipment> _modifiable(
    DatabaseExecutor db,
    AppUser actor,
    int id,
  ) async {
    final s = await _require(db, id);
    if (actor.isAdmin || s.ownerId != actor.id) throw const PermissionDenied();
    ShipmentRules.ensureModifiable(s);
    return s;
  }
}
