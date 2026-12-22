import 'package:flutter/foundation.dart';

import '../core/errors.dart';
import '../data/repositories/shipment_repository.dart';
import '../domain/models/app_user.dart';
import '../domain/models/shipment.dart';
import '../domain/models/shipment_status.dart';

/// Нэвтэрсэн хэрэглэгчийн ачааны жагсаалт ба нэмэх/засах/устгах.
///
/// [setUser]-ийг AuthProvider өөрчлөгдөх бүрт ProxyProvider дуудна:
/// хэрэглэгч солигдвол жагсаалтыг цэвэрлээд шинээр ачаална.
class UserShipmentsProvider extends ChangeNotifier {
  UserShipmentsProvider(this._repository);

  final ShipmentRepository _repository;

  AppUser? _user;
  List<Shipment> _shipments = const [];
  bool _loading = false;
  String? _error;

  /// Хуучин хүсэлтийн хариу шинэ хэрэглэгчийн жагсаалтыг дарахгүй байх.
  int _generation = 0;

  List<Shipment> get shipments => _shipments;
  bool get loading => _loading;
  String? get error => _error;

  /// Анхны ачаалалт дуусаагүй (жагсаалт хоосон ч «хоосон төлөв» биш).
  bool get initialLoading => _loading && _shipments.isEmpty;

  int get total => _shipments.length;

  /// Олгогдоогүй, үнэ тооцогдсон ачааны нийт дүн.
  int get unpaidTotal => _shipments
      .where((s) => s.isUnpaid)
      .fold(0, (sum, s) => sum + s.priceMnt!);

  int countOf(ShipmentStatus status) =>
      _shipments.where((s) => s.status == status).length;

  Shipment? byId(int id) {
    for (final s in _shipments) {
      if (s.id == id) return s;
    }
    return null;
  }

  void setUser(AppUser? user) {
    if (user?.id == _user?.id) return;
    _user = user;
    _generation++;
    _shipments = const [];
    _error = null;
    // Админ өөрийн жагсаалтгүй (бүх ачааг AdminShipmentsProvider харуулна).
    if (user != null && !user.isAdmin) {
      _loading = true;
      // build дотор notifyListeners дуудахгүйн тулд дараагийн microtask-д.
      Future.microtask(_fetch);
    } else {
      _loading = false;
    }
  }

  Future<void> refresh() async {
    if (_user == null) return;
    _loading = true;
    _error = null;
    notifyListeners();
    await _fetch();
  }

  Future<void> _fetch() async {
    final user = _user;
    if (user == null) return;
    final generation = _generation;
    try {
      final list = await _repository.listByOwner(user.id);
      if (generation != _generation) return;
      _shipments = list;
      _error = null;
    } catch (_) {
      if (generation != _generation) return;
      _error = 'Ачааны жагсаалтыг уншиж чадсангүй.';
    }
    _loading = false;
    notifyListeners();
  }

  /// Алдаа бол [AppException] шиднэ (форм дээр харуулна).
  Future<Shipment> create({
    required String trackingCode,
    required String description,
  }) async {
    final created = await _repository.create(
      owner: _requireUser(),
      trackingCode: trackingCode,
      description: description,
    );
    _shipments = [created, ..._shipments];
    _afterMutation();
    notifyListeners();
    return created;
  }

  Future<Shipment> updateDescription(int id, String description) async {
    final updated = await _repository.updateDescription(
      actor: _requireUser(),
      id: id,
      description: description,
    );
    _shipments = [for (final s in _shipments) s.id == id ? updated : s];
    _afterMutation();
    notifyListeners();
    return updated;
  }

  Future<void> delete(int id) async {
    await _repository.delete(actor: _requireUser(), id: id);
    _shipments = _shipments.where((s) => s.id != id).toList();
    _afterMutation();
    notifyListeners();
  }

  /// Мутацийн өмнө эхэлсэн уншилт шинэ өөрчлөлтийг дарж бичихгүй байх:
  /// тэр хариуг хүчингүй болгоод дахин уншина.
  void _afterMutation() {
    if (!_loading) return;
    _generation++;
    Future.microtask(_fetch);
  }

  AppUser _requireUser() {
    final user = _user;
    if (user == null) throw const PermissionDenied('Нэвтэрнэ үү.');
    return user;
  }
}
