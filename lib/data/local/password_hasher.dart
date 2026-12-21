import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Нууц үгийг ил текстээр хадгалахгүй: хэрэглэгч бүрд санамсаргүй salt
/// үүсгэж, SHA-256(salt + нууц үг)-ийг л хадгална.
abstract final class PasswordHasher {
  static final _random = Random.secure();

  /// 16 байт санамсаргүй salt (base64).
  static String generateSalt() =>
      base64Url.encode(List<int>.generate(16, (_) => _random.nextInt(256)));

  static String hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  static bool verify(String password, String salt, String expectedHash) {
    final actual = hash(password, salt);
    // Тогтмол хугацаат харьцуулалт: эхний ялгаатай тэмдэгт дээр зогсохгүй.
    if (actual.length != expectedHash.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return diff == 0;
  }
}
