import 'package:flutter/foundation.dart';

import '../core/errors.dart';
import '../data/repositories/shipment_repository.dart';
import '../domain/models/app_user.dart';
import '../domain/models/shipment.dart';
import '../domain/models/shipment_status.dart';
import '../domain/shipment_filter.dart';

/// Админы «Бүх ачаа»: жагсаалт, шүүлт/хайлт, жинлэх, төлөв солих.
///
/// [setUser]-ийг AuthProvider өөрчлөгдөх бүрт ProxyProvider дуудна.
/// Админ нэвтэрсэн үед л ачаална.
///
/// Шүүлтийг санах ойд хийнэ: бүх ачаа нэг удаа ачаалагдаж, чип дээрх тоо,
/// төлөвийн тойм, жагсаалт гурав нэг өгөгдлөөс зөрөхгүй тооцогдоно.
class AdminShipmentsProvider extends ChangeNotifier {
  AdminShipmentsProvider(this._repository);

  final ShipmentRepository _repository;

  AppUser? _user;
  List<Shipment> _shipments = const [];
  bool _loading = false;
  String? _error;
  ShipmentFilter _filter = const ShipmentFilter();

  /// Хуучин хүсэлтийн хариу шинэ хэрэглэгчийн жагсаалтыг дарахгүй байх.
  int _generation = 0;

  /// Бүх ачаа (шүүлтгүй), шинэ нь эхэндээ.
  List<Shipment> get shipments => _shipments;
  bool get loading => _loading;
  String? get error => _error;
  bool get initialLoading => _loading && _shipments.isEmpty;
  ShipmentFilter get filter => _filter;

  int get total => _shipments.length;

  /// Бүх шүүлтэд таарах ачаа: жагсаалтад харагдана.
  List<Shipment> get visible => _shipments.where(_filter.matches).toList();

  /// Хугацаа, хайлтад таарах ачаа (төлвийг тооцохгүй): чипийн тоо, тойм.
  List<Shipment> get inScope =>
      _shipments.where(_filter.matchesExceptStatus).toList();

  Map<ShipmentStatus, int> get counts {
    final result = {for (final s in ShipmentStatus.values) s: 0};
    for (final s in inScope) {
      result[s.status] = result[s.status]! + 1;
    }
    return result;
  }

  Shipment? byId(int id) {
    for (final s in _shipments) {
      if (s.id == id) return s;
    }
    return null;
  }

  // ---- Шүүлт ----

  /// Сонгосон чипийг дахин дарвал шүүлт арилна.
  void toggleStatus(ShipmentStatus status) =>
      _setFilter(_filter.withStatus(_filter.status == status ? null : status));

  void setQuery(String query) => _setFilter(_filter.withQuery(query));

  void setDateRange(DateTime? from, DateTime? to) =>
      _setFilter(_filter.withDateRange(from, to));

  void clearFilters() => _setFilter(const ShipmentFilter());

  void _setFilter(ShipmentFilter f) {
    _filter = f;
    notifyListeners();
  }

  // ---- Ачаалалт ----

  void setUser(AppUser? user) {
    if (user?.id == _user?.id) return;
    _user = user;
    _generation++;
    _shipments = const [];
    _error = null;
    _filter = const ShipmentFilter();
    if (user != null && user.isAdmin) {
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
    if (user == null || !user.isAdmin) return;
    final generation = _generation;
    try {
      final list = await _repository.listAll(actor: user);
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

  // ---- Жинлэх, төлөв солих ----

  /// Алдаа бол [AppException] шиднэ (дэлгэц дээр харуулна).
  Future<Shipment> setWeight(int id, double weightKg) => _mutate(
    () => _repository.setWeight(
      actor: _requireUser(),
      id: id,
      weightKg: weightKg,
    ),
  );

  Future<Shipment> changeStatus(int id, ShipmentStatus to) => _mutate(
    () => _repository.changeStatus(actor: _requireUser(), id: id, to: to),
  );

  Future<Shipment> _mutate(Future<Shipment> Function() action) async {
    final updated = await action();
    _shipments = [for (final s in _shipments) s.id == updated.id ? updated : s];
    // Мутацийн өмнө эхэлсэн уншилт шинэ утгыг дарж бичихгүй байх.
    if (_loading) {
      _generation++;
      Future.microtask(_fetch);
    }
    notifyListeners();
    return updated;
  }

  AppUser _requireUser() {
    final user = _user;
    if (user == null) throw const PermissionDenied('Нэвтэрнэ үү.');
    return user;
  }
}
