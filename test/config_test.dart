import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/core/config.dart';

void main() {
  test('утсыг firestore.rules-ийн шалгадаг и-мэйл болгоно', () {
    expect(AppConfig.phoneToEmail(' 99112233 '), '99112233@silkroad.app');
  });

  // firestore.rules: users/{uid} үүсгэхэд `phone + '@silkroad.app'`,
  // админд adminEmail()-ийг шалгана. Домэйн зөрвөл бүртгэл, админы
  // нэвтрэлт Firestore дээр татгалзагдана.
  test('firestore.rules дахь домэйн, админы и-мэйл апптай ижил', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("'@${AppConfig.emailDomain}'"));
    expect(
      rules,
      contains("return '${AppConfig.phoneToEmail(AppConfig.adminPhone)}';"),
    );
  });
}
