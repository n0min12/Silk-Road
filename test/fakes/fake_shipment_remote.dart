import 'package:silk_road/data/remote/shipment_remote.dart';
import 'package:silk_road/domain/models/shipment_status.dart';

/// Санах ойн «Firestore». firestore.rules-ийн гол нөхцлүүдийг дуурайна:
/// эзэмшигч өөрийнхөө, админ бүгдийг; өөр хүний трак кодыг давхар бүртгэхгүй.
class FakeShipmentRemote implements ShipmentRemote {
  FakeShipmentRemote({this.adminUids = const {}});

  final Set<String> adminUids;
  final docs = <String, RemoteShipment>{};
  final histories = <String, List<RemoteHistory>>{};

  @override
  String? currentUid;

  /// Интернетгүй.
  bool offline = false;

  /// Rules бүх бичилтийг татгалзана (жишээ нь deploy буруу).
  bool denyWrites = false;

  int writes = 0;

  bool get _isAdmin => adminUids.contains(currentUid);

  void _check({bool write = false}) {
    if (offline) throw const RemoteUnavailable();
    if (currentUid == null) throw const RemoteDenied('unauthenticated');
    if (write && denyWrites) throw const RemoteDenied();
  }

  void _ownerOrAdmin(String code) {
    final d = docs[code];
    if (d == null) throw const RemoteDenied('not-found');
    if (!_isAdmin && d.ownerUid != currentUid) throw const RemoteDenied();
  }

  @override
  Future<List<RemoteShipment>> listByOwner(String ownerUid) async {
    _check();
    if (ownerUid != currentUid) throw const RemoteDenied();
    return docs.values.where((d) => d.ownerUid == ownerUid).toList();
  }

  @override
  Future<List<RemoteShipment>> listAll() async {
    _check();
    if (!_isAdmin) throw const RemoteDenied();
    return docs.values.toList();
  }

  @override
  Future<RemoteShipment?> find(String code) async {
    _check();
    if (docs.containsKey(code)) _ownerOrAdmin(code);
    return docs[code];
  }

  @override
  Future<List<RemoteHistory>> history(String code) async {
    _check();
    _ownerOrAdmin(code);
    return [...?histories[code]];
  }

  @override
  Future<void> create(RemoteShipment s) async {
    _check(write: true);
    if (s.ownerUid != currentUid || s.status != ShipmentStatus.registered) {
      throw const RemoteDenied();
    }
    // Өөр хүний баримтыг дарж бичихгүй (Rules: update by non-owner).
    final existing = docs[s.trackingCode];
    if (existing != null && existing.ownerUid != currentUid) {
      throw const RemoteDenied();
    }
    writes++;
    docs[s.trackingCode] = s;
    histories[s.trackingCode] = [
      RemoteHistory(ShipmentStatus.registered, s.createdAt),
    ];
  }

  @override
  Future<void> updateDescription(
    String code,
    String description,
    DateTime at,
  ) async {
    _check(write: true);
    _ownerOrAdmin(code);
    writes++;
    docs[code] = _copy(docs[code]!, description: description, updatedAt: at);
  }

  @override
  Future<void> delete(String code) async {
    _check(write: true);
    _ownerOrAdmin(code);
    writes++;
    docs.remove(code);
    histories.remove(code);
  }

  @override
  Future<void> setWeight(
    String code,
    double weightKg,
    int priceMnt,
    DateTime at,
  ) async {
    _check(write: true);
    if (!_isAdmin) throw const RemoteDenied();
    _ownerOrAdmin(code);
    writes++;
    docs[code] = _copy(
      docs[code]!,
      weightKg: weightKg,
      priceMnt: priceMnt,
      updatedAt: at,
    );
  }

  @override
  Future<void> changeStatus(String code, ShipmentStatus to, DateTime at) async {
    _check(write: true);
    if (!_isAdmin) throw const RemoteDenied();
    _ownerOrAdmin(code);
    writes++;
    docs[code] = _copy(docs[code]!, status: to, updatedAt: at);
    histories.putIfAbsent(code, () => []).add(RemoteHistory(to, at));
  }

  static RemoteShipment _copy(
    RemoteShipment s, {
    String? description,
    double? weightKg,
    int? priceMnt,
    ShipmentStatus? status,
    DateTime? updatedAt,
  }) => RemoteShipment(
    trackingCode: s.trackingCode,
    ownerUid: s.ownerUid,
    ownerName: s.ownerName,
    ownerPhone: s.ownerPhone,
    description: description ?? s.description,
    status: status ?? s.status,
    weightKg: weightKg ?? s.weightKg,
    priceMnt: priceMnt ?? s.priceMnt,
    createdAt: s.createdAt,
    updatedAt: updatedAt ?? s.updatedAt,
  );
}
