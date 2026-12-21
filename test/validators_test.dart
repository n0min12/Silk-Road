import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/core/validators.dart';

void main() {
  group('Validators.phone', () {
    test('8 оронтой, 6–9-өөр эхэлсэн утас зөв', () {
      expect(Validators.phone('99112233'), isNull);
      expect(Validators.phone('60000000'), isNull);
    });

    test('буруу утсанд алдаа өгнө', () {
      expect(Validators.phone(''), isNotNull);
      expect(Validators.phone('5911223'), isNotNull); // 7 орон
      expect(Validators.phone('59112233'), isNotNull); // 5-аар эхэлсэн
      expect(Validators.phone('991122334'), isNotNull); // 9 орон
      expect(Validators.phone('9911a233'), isNotNull);
    });
  });

  test('нууц үг хамгийн багадаа 6 тэмдэгт', () {
    expect(Validators.password('12345'), isNotNull);
    expect(Validators.password('123456'), isNull);
  });

  test('нууц үг давтах нь таарах ёстой', () {
    expect(Validators.confirmPassword('abcdef', 'abcdeg'), isNotNull);
    expect(Validators.confirmPassword('abcdef', 'abcdef'), isNull);
  });

  test('нэр хоосон байж болохгүй', () {
    expect(Validators.name('   '), isNotNull);
    expect(Validators.name('Бат'), isNull);
  });
}
