import '../../domain/models/shipment_status.dart';

/// Сервер дээрх (Firestore) ачаа. Трак код нь баримтын id тул давхардахгүй.
///
/// SQLite-ийн `id`, `owner_id` нь төхөөрөмж бүрт өөр байдаг тул сервер
/// дээр эзэмшигчийг Firebase uid-аар ([ownerUid]) тодорхойлно.
class RemoteShipment {
  const RemoteShipment({
    required this.trackingCode,
    required this.ownerUid,
    required this.ownerName,
    required this.ownerPhone,
    required this.description,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.weightKg,
    this.priceMnt,
  });

  final String trackingCode;
  final String ownerUid;
  final String ownerName;
  final String ownerPhone;
  final String description;
  final ShipmentStatus status;
  final double? weightKg;
  final int? priceMnt;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// `shipments/{code}/history/{id}` баримт.
class RemoteHistory {
  const RemoteHistory(this.status, this.changedAt);

  final ShipmentStatus status;
  final DateTime changedAt;
}

/// Серверийн алдаа. UI-д шууд хүрэхгүй: синк repository үүнийг
/// [RuleViolation]/[PermissionDenied] болгох эсвэл SQLite-аар үргэлжлүүлнэ.
sealed class RemoteException implements Exception {
  const RemoteException(this.reason);

  final String reason;

  @override
  String toString() => '$runtimeType: $reason';
}

/// Security Rules татгалзсан, эсвэл баримт олдсонгүй.
class RemoteDenied extends RemoteException {
  const RemoteDenied([super.reason = 'permission-denied']);
}

/// Интернетгүй, хугацаа хэтэрсэн. Бичих хүсэлтийг Firestore SDK өөрөө
/// хадгалж, холболт сэргэмэгц илгээнэ.
class RemoteUnavailable extends RemoteException {
  const RemoteUnavailable([super.reason = 'unavailable']);
}

/// Ачааны серверийн давхарга. Тестэд хуурамч хэрэгжүүлэлтээр солигдоно.
abstract interface class ShipmentRemote {
  /// Firebase-д нэвтэрсэн хэрэглэгчийн uid. `null` бол интернетгүй үед
  /// SQLite-аар нэвтэрсэн: зөвхөн төхөөрөмж дээр ажиллана.
  String? get currentUid;

  Future<List<RemoteShipment>> listByOwner(String ownerUid);

  /// Зөвхөн админд (Rules).
  Future<List<RemoteShipment>> listAll();

  Future<RemoteShipment?> find(String code);

  Future<List<RemoteHistory>> history(String code);

  /// Ачаа ба анхны «Бүртгүүлсэн» түүхийг нэг batch-д бичнэ.
  Future<void> create(RemoteShipment s);

  Future<void> updateDescription(String code, String description, DateTime at);

  /// Түүхийн хамт устгана.
  Future<void> delete(String code);

  Future<void> setWeight(
    String code,
    double weightKg,
    int priceMnt,
    DateTime at,
  );

  /// Төлөв ба түүхийг нэг batch-д бичнэ.
  Future<void> changeStatus(String code, ShipmentStatus to, DateTime at);
}
