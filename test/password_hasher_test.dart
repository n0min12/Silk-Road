import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/data/local/password_hasher.dart';

void main() {
  test('hash нь нууц үгийг ил агуулахгүй, verify зөв ажиллана', () {
    final salt = PasswordHasher.generateSalt();
    final hash = PasswordHasher.hash('secret123', salt);
    expect(hash, isNot(contains('secret123')));
    expect(PasswordHasher.verify('secret123', salt, hash), isTrue);
    expect(PasswordHasher.verify('secret124', salt, hash), isFalse);
  });

  test('ижил нууц үг өөр salt-тай бол өөр hash', () {
    final a = PasswordHasher.hash('secret123', PasswordHasher.generateSalt());
    final b = PasswordHasher.hash('secret123', PasswordHasher.generateSalt());
    expect(a, isNot(b));
  });
}
