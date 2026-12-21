import 'package:flutter/foundation.dart';

import '../core/errors.dart';
import '../data/local/session_storage.dart';
import '../data/repositories/auth_repository.dart';
import '../domain/models/app_user.dart';

/// Нэвтрэлтийн төлөв. Router нь үүнийг сонсож, төлөв өөрчлөгдөх бүрт
/// redirect-ээ дахин шалгана.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository, this._session);

  final AuthRepository _repository;
  final SessionStorage _session;

  AppUser? _user;
  bool _initialized = false;
  bool _busy = false;
  String? _error;

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;

  /// Хадгалсан session-ийг сэргээж дуустал `false` (splash дэлгэц).
  bool get initialized => _initialized;

  /// Нэвтрэх/бүртгүүлэх хүсэлт явж байх үед товчийг идэвхгүй болгоно.
  bool get busy => _busy;

  /// Сүүлийн алдааны мессеж (буруу нууц үг, давхар утас г.м.).
  String? get error => _error;

  /// Апп асахад: хадгалсан id байвал тэр хэрэглэгчийг ачаална.
  Future<void> restoreSession() async {
    try {
      final id = _session.readUserId();
      if (id != null) {
        _user = await _repository.findById(id);
        // Хэрэглэгч устсан бол хуучин session-ийг цэвэрлэнэ.
        if (_user == null) await _session.clear();
      }
    } catch (_) {
      // Сэргээж чадаагүй бол login руу явуулна (splash дээр гацахгүй).
      _user = null;
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  Future<bool> login({required String phone, required String password}) =>
      _run(() => _repository.login(phone: phone, password: password));

  Future<bool> register({
    required String name,
    required String phone,
    required String password,
  }) => _run(
    () => _repository.register(name: name, phone: phone, password: password),
  );

  Future<void> logout() async {
    await _repository.logout();
    await _session.clear();
    _user = null;
    _error = null;
    notifyListeners();
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  /// Амжилттай бол хэрэглэгчийг хадгалж `true`; алдаа бол [error]-т бичнэ.
  Future<bool> _run(Future<AppUser> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final user = await action();
      await _session.saveUserId(user.id);
      _user = user;
      return true;
    } on AppException catch (e) {
      _error = e.message;
      return false;
    } catch (_) {
      _error = 'Алдаа гарлаа. Дахин оролдоно уу.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
