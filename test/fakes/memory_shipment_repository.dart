import 'package:silk_road/core/errors.dart';
import 'package:silk_road/data/repositories/shipment_repository.dart';
import 'package:silk_road/domain/models/app_user.dart';
import 'package:silk_road/domain/models/shipment.dart';
import 'package:silk_road/domain/models/shipment_status.dart';
import 'package:silk_road/domain/models/status_history.dart';
import 'package:silk_road/domain/permissions.dart';
import 'package:silk_road/domain/pricing.dart';
import 'package:silk_road/domain/shipment_rules.dart';

/// SQLite-гүй, санах ойн repository: widget тестэд (SQLite-ийн хувилбарыг
/// shipment_repository_test шалгадаг). Дүрэм, эрхийг адилхан шалгана.
class MemoryShipmentRepository implements ShipmentRepository {
  /// Хэрэглэгчийн id → (нэр, утас): админы жагсаалтын JOIN-ийг дуурайна.
  MemoryShipmentRepository({this.owners = const {}});

  final Map<int, (String, String)> owners;
  final items = <Shipment>[];
  final _history = <StatusHistory>[];
  var _nextId = 1;

  DateTime now = DateTime(2026, 12, 18, 9, 30);

  Shipment _withOwner(Shipment s) {
    final o = owners[s.ownerId];
    if (o == null) return s;
    return Shipment.fromMap({
      ...s.toMap(),
      'owner_name': o.$1,
      'owner_phone': o.$2,
    });
  }

  int _index(int id) {
    final i = items.indexWhere((s) => s.id == id);
    if (i < 0) throw const RuleViolation('Ачаа олдсонгүй.');
    return i;
  }

  /// Тестийн өгөгдөл: дурын төлөв, огноотой ачаа шууд нэмнэ.
  Shipment seed({
    required int ownerId,
    required String code,
    String description = 'Бараа',
    ShipmentStatus status = ShipmentStatus.registered,
    double? weightKg,
    DateTime? createdAt,
  }) {
    final at = createdAt ?? now;
    final s = _withOwner(
      Shipment(
        id: _nextId++,
        ownerId: ownerId,
        trackingCode: code,
        description: description,
        status: status,
        weightKg: weightKg,
        priceMnt: weightKg == null ? null : Pricing.priceFor(weightKg),
        createdAt: at,
        updatedAt: at,
      ),
    );
    items.add(s);
    for (final st in ShipmentStatus.values.take(status.index + 1)) {
      _history.add(
        StatusHistory(
          id: _history.length + 1,
          shipmentId: s.id,
          status: st,
          changedAt: at,
        ),
      );
    }
    return s;
  }

  @override
  Future<List<Shipment>> listByOwner(int ownerId) async =>
      items.where((s) => s.ownerId == ownerId).toList().reversed.toList();

  @override
  Future<Shipment?> findById(int id) async =>
      items.where((s) => s.id == id).firstOrNull;

  @override
  Future<List<StatusHistory>> history(int shipmentId) async =>
      _history.where((h) => h.shipmentId == shipmentId).toList();

  @override
  Future<Shipment> create({
    required AppUser owner,
    required String trackingCode,
    required String description,
  }) async {
    final code = SqliteShipmentRepository.normalizeCode(trackingCode);
    if (items.any((s) => s.trackingCode == code)) {
      throw const RuleViolation('Энэ трак код бүртгэлтэй байна.');
    }
    return seed(ownerId: owner.id, code: code, description: description.trim());
  }

  @override
  Future<Shipment> updateDescription({
    required AppUser actor,
    required int id,
    required String description,
  }) async {
    final i = _index(id);
    return items[i] = items[i].copyWith(description: description.trim());
  }

  @override
  Future<void> delete({required AppUser actor, required int id}) async =>
      items.removeWhere((s) => s.id == id);

  @override
  Future<List<Shipment>> listAll({required AppUser actor}) async {
    if (!Permissions.canManage(actor)) throw const PermissionDenied();
    return items.reversed.toList();
  }

  @override
  Future<Shipment> setWeight({
    required AppUser actor,
    required int id,
    required double weightKg,
  }) async {
    if (!Permissions.canManage(actor)) throw const PermissionDenied();
    final i = _index(id);
    ShipmentRules.ensureWeighable(items[i], weightKg);
    return items[i] = items[i].copyWith(
      weightKg: weightKg,
      priceMnt: Pricing.priceFor(weightKg),
    );
  }

  @override
  Future<Shipment> changeStatus({
    required AppUser actor,
    required int id,
    required ShipmentStatus to,
  }) async {
    if (!Permissions.canManage(actor)) throw const PermissionDenied();
    final i = _index(id);
    ShipmentRules.ensureTransition(items[i], to);
    _history.add(
      StatusHistory(
        id: _history.length + 1,
        shipmentId: id,
        status: to,
        changedAt: now,
      ),
    );
    return items[i] = items[i].copyWith(status: to);
  }
}
