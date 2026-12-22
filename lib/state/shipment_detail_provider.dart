import 'package:flutter/foundation.dart';

import '../core/errors.dart';
import '../data/repositories/shipment_repository.dart';
import '../domain/models/app_user.dart';
import '../domain/models/shipment.dart';
import '../domain/models/status_history.dart';
import '../domain/permissions.dart';

/// Нэг ачааны дэлгэрэнгүй ба төлвийн түүх.
class ShipmentDetailProvider extends ChangeNotifier {
  ShipmentDetailProvider(
    this._repository, {
    required this.user,
    required this.id,
  });

  final ShipmentRepository _repository;
  final AppUser user;
  final int id;

  Shipment? _shipment;
  List<StatusHistory> _history = const [];
  bool _loading = true;
  String? _error;
  bool _disposed = false;

  Shipment? get shipment => _shipment;
  List<StatusHistory> get history => _history;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    _loading = true;
    _error = null;
    _notify();
    try {
      final s = await _repository.findById(id);
      if (s == null) throw const RuleViolation('Ачаа олдсонгүй.');
      // Өөр хүний ачааны id-г URL-аар оруулсан ч харуулахгүй.
      if (!Permissions.canView(user, s)) throw const PermissionDenied();
      _shipment = s;
      _history = await _repository.history(id);
    } on AppException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Ачааны мэдээллийг уншиж чадсангүй.';
    }
    _loading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
