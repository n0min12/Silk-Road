import 'package:flutter/foundation.dart';

import '../../core/errors.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/shipment.dart';
import '../../domain/models/shipment_status.dart';
import '../../domain/models/status_history.dart';
import '../../domain/permissions.dart';
import '../../domain/shipment_rules.dart';
import '../local/shipment_sync_store.dart';
import '../remote/shipment_remote.dart';
import 'shipment_repository.dart';

/// Ачааг SQLite (төхөөрөмж) болон Firestore (сервер) хоёуланд хадгална.
///
/// **Бичих:** эхлээд SQLite ([SqliteShipmentRepository] эрх, дүрмийг шалгаж
/// ойлгомжтой алдаа өгнө), дараа нь Firestore (Security Rules дахин шалгана).
/// - Сервер татгалзвал SQLite-ийн өөрчлөлтийг серверийнхээр буцааж,
///   алдаа шиднэ.
/// - Интернетгүй бол SQLite-д үлдэнэ; Firestore SDK хүсэлтийг хадгалж,
///   холболт сэргэмэгц илгээнэ.
///
/// **Унших:** жагсаалт ачаалах бүрт серверээс татаж SQLite-д буулгаад,
/// SQLite-аас буцаана. Интернетгүй бол SQLite-ийн хуулбар харагдана.
///
/// **Firebase-гүй нэвтрэлт** (интернетгүй үед SQLite-аар нэвтэрсэн):
/// - шинэ ачаа зөвхөн төхөөрөмж дээр хадгалагдаж, дараагийн синкээр илгээгдэнэ;
/// - сервер дээр байгаа ачааг засах, устгах, жинлэх, төлөв солих боломжгүй:
///   эс тэгвээс дараагийн синк өөрчлөлтийг дарж бичнэ.
class SyncedShipmentRepository implements ShipmentRepository {
  SyncedShipmentRepository(this._local, this._store, this._remote);

  final SqliteShipmentRepository _local;
  final ShipmentSyncStore _store;
  final ShipmentRemote _remote;

  static const offlineMessage =
      'Сервертэй холбогдоогүй байна. Интернэтэд холбогдоод дахин нэвтэрнэ үү.';

  /// [user] Firebase-д нэвтэрсэн эсэх.
  bool _signedIn(AppUser user) {
    final uid = _remote.currentUid;
    return uid != null && uid == user.firebaseUid;
  }

  // ---- Унших ----

  @override
  Future<List<Shipment>> listByOwner(int ownerId) async {
    final uid = _remote.currentUid;
    if (uid != null && uid == await _store.firebaseUidOf(ownerId)) {
      await _quietly(() async {
        final remote = await _remote.listByOwner(uid);
        final pending = await _store.applyServerList(
          remote,
          scopeOwnerId: ownerId,
        );
        await _uploadPending(pending, uid);
      });
    }
    return _local.listByOwner(ownerId);
  }

  @override
  Future<List<Shipment>> listAll({required AppUser actor}) async {
    if (!Permissions.canManage(actor)) throw const PermissionDenied();
    if (_signedIn(actor)) {
      // Хараахан илгээгдээгүй (synced = 0) ачааг эзэмшигч нь өөрөө илгээнэ.
      await _quietly(() async {
        await _store.applyServerList(await _remote.listAll());
      });
    }
    return _local.listAll(actor: actor);
  }

  @override
  Future<Shipment?> findById(int id) => _local.findById(id);

  @override
  Future<List<StatusHistory>> history(int shipmentId) async {
    final s = await _local.findById(shipmentId);
    if (s != null && _remote.currentUid != null) {
      await _quietly(() async {
        final remote = await _remote.history(s.trackingCode);
        if (remote.isNotEmpty) {
          await _store.replaceHistory(shipmentId, remote);
        }
      });
    }
    return _local.history(shipmentId);
  }

  // ---- Хэрэглэгч ----

  @override
  Future<Shipment> create({
    required AppUser owner,
    required String trackingCode,
    required String description,
  }) async {
    final s = await _local.create(
      owner: owner,
      trackingCode: trackingCode,
      description: description,
    );
    if (!_signedIn(owner)) return s; // дараагийн синкээр илгээгдэнэ

    try {
      await _remote.create(_toRemote(s, owner.firebaseUid!, owner));
      await _store.setSynced(s.id, true);
    } on RemoteDenied {
      // Ихэвчлэн өөр хэрэглэгч энэ трак кодыг өөр төхөөрөмжөөс бүртгэсэн.
      await _store.deleteById(s.id);
      throw const RuleViolation('Энэ трак код бүртгэлтэй байна.');
    } on RemoteUnavailable {
      // SQLite-д хадгалагдсан; SDK холболт сэргэхэд илгээнэ.
    }
    return s;
  }

  @override
  Future<Shipment> updateDescription({
    required AppUser actor,
    required int id,
    required String description,
  }) async {
    await _ensureCanWrite(actor, id);
    final s = await _local.updateDescription(
      actor: actor,
      id: id,
      description: description,
    );
    await _push(
      s.id,
      s.trackingCode,
      () =>
          _remote.updateDescription(s.trackingCode, s.description, s.updatedAt),
    );
    return s;
  }

  @override
  /// Устгахад эхлээд сервер, дараа нь SQLite: сервер татгалзвал SQLite-д
  /// юу ч өөрчлөгдөөгүй байна (устгасныг сэргээвэл id нь өөр болно).
  @override
  Future<void> delete({required AppUser actor, required int id}) async {
    final s = await _local.findById(id);
    if (s == null) return _local.delete(actor: actor, id: id); // «олдсонгүй»
    // SqliteShipmentRepository-тэй ижил шалгалт, юу ч бичихээс өмнө.
    if (actor.isAdmin || s.ownerId != actor.id) throw const PermissionDenied();
    ShipmentRules.ensureModifiable(s);
    await _ensureCanWrite(actor, id);

    if (_signedIn(actor)) {
      try {
        await _remote.delete(s.trackingCode);
      } on RemoteDenied {
        // Синк хийгдээгүй ачаа сервер дээр байхгүй байж болно: хэвийн.
        if (await _store.isSynced(id)) {
          throw const PermissionDenied('Сервер устгахыг зөвшөөрсөнгүй.');
        }
      } on RemoteUnavailable {
        // SDK холболт сэргэхэд устгана.
      }
    }
    await _local.delete(actor: actor, id: id);
  }

  // ---- Админ ----

  @override
  Future<Shipment> setWeight({
    required AppUser actor,
    required int id,
    required double weightKg,
  }) async {
    _ensureAdminSignedIn(actor);
    final s = await _local.setWeight(actor: actor, id: id, weightKg: weightKg);
    await _push(
      s.id,
      s.trackingCode,
      () => _remote.setWeight(
        s.trackingCode,
        s.weightKg!,
        s.priceMnt!,
        s.updatedAt,
      ),
    );
    return s;
  }

  @override
  Future<Shipment> changeStatus({
    required AppUser actor,
    required int id,
    required ShipmentStatus to,
  }) async {
    _ensureAdminSignedIn(actor);
    final s = await _local.changeStatus(actor: actor, id: id, to: to);
    await _push(
      s.id,
      s.trackingCode,
      () => _remote.changeStatus(s.trackingCode, to, s.updatedAt),
    );
    return s;
  }

  // ---- Туслах ----

  /// Админы өөрчлөлт бусад төхөөрөмжид хүрэх ёстой тул Firebase заавал.
  void _ensureAdminSignedIn(AppUser actor) {
    if (Permissions.canManage(actor) && !_signedIn(actor)) {
      throw const RuleViolation(offlineMessage);
    }
  }

  /// Сервер дээр байгаа ачааг Firebase-гүйгээр засвал дараагийн синк
  /// дарж бичнэ: тиймээс зөвшөөрөхгүй.
  Future<void> _ensureCanWrite(AppUser actor, int id) async {
    if (!_signedIn(actor) && await _store.isSynced(id)) {
      throw const RuleViolation(offlineMessage);
    }
  }

  /// SQLite-д бичигдсэн өөрчлөлтийг сервер рүү илгээнэ.
  Future<void> _push(int id, String code, Future<void> Function() send) async {
    try {
      await send();
      await _store.setSynced(id, true);
    } on RemoteDenied {
      await _restore(code);
      throw const PermissionDenied(
        'Сервер энэ өөрчлөлтийг зөвшөөрсөнгүй. Серверийн утгыг сэргээлээ.',
      );
    } on RemoteUnavailable {
      // SDK холболт сэргэхэд илгээнэ; дараагийн синк баталгаажуулна.
    }
  }

  /// SQLite-ийг серверийн утгаар буцаана.
  Future<void> _restore(String code) => _quietly(() async {
    final r = await _remote.find(code);
    if (r != null) await _store.applyServerOne(r);
  });

  /// Firebase-гүй нэвтэрсэн үед үүссэн «Бүртгүүлсэн» ачааг илгээнэ.
  Future<void> _uploadPending(
    List<LocalShipmentRow> pending,
    String uid,
  ) async {
    for (final row in pending) {
      if (row.status != ShipmentStatus.registered) continue;
      final s = await _local.findById(row.id);
      if (s == null) continue;
      try {
        await _remote.create(_toRemote(s, uid, null));
        await _store.setSynced(row.id, true);
      } on RemoteException catch (e) {
        debugPrint('Ачаа ${row.code} илгээгдсэнгүй: $e');
      }
    }
  }

  /// Интернетгүй, Rules deploy хийгдээгүй, серверийн өгөгдөл SQLite-ийн
  /// CHECK-д таараагүй г.м. үед синкийг алгасаж SQLite-аар үргэлжилнэ:
  /// жагсаалт алдаа биш, сүүлийн хуулбараа харуулна.
  static Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } on Exception catch (e) {
      debugPrint('Firestore синк алгаслаа: $e');
    }
  }

  static RemoteShipment _toRemote(Shipment s, String uid, AppUser? owner) =>
      RemoteShipment(
        trackingCode: s.trackingCode,
        ownerUid: uid,
        ownerName: owner?.name ?? s.ownerName ?? '',
        ownerPhone: owner?.phone ?? s.ownerPhone ?? '',
        description: s.description,
        status: s.status,
        weightKg: s.weightKg,
        priceMnt: s.priceMnt,
        createdAt: s.createdAt,
        updatedAt: s.updatedAt,
      );
}
