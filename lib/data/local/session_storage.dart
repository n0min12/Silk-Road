import 'package:shared_preferences/shared_preferences.dart';

/// Нэвтэрсэн хэрэглэгчийн id-г хадгална: апп хаагаад нээхэд нэвтэрсэн хэвээр.
class SessionStorage {
  SessionStorage(this._prefs);

  final SharedPreferences _prefs;

  static const _key = 'session_user_id';

  int? readUserId() => _prefs.getInt(_key);

  Future<void> saveUserId(int id) => _prefs.setInt(_key, id);

  Future<void> clear() => _prefs.remove(_key);
}
