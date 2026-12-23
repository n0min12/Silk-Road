/// Аппын тогтмол тохиргоо.
abstract final class AppConfig {
  // TODO: Оюутны кодоо шалгаад зөв цифрийг оруулна (одоо 5 → 3000₮/кг).
  static const studentCodeLastDigit = 5;

  static const tariffPerKg = 2500 + 100 * studentCodeLastDigit;
  static const minPriceMnt = 3000;

  /// Өгөгдлийн сан анх үүсэхэд нэмэгдэх туршилтын админ (README-д бичнэ).
  static const adminName = 'Админ';
  static const adminPhone = '99000000';
  static const adminPassword = 'admin123';

  /// Firebase Auth утсаар биш и-мэйлээр нэвтэрдэг тул утсыг
  /// `99112233@silkroad.app` хэлбэрийн и-мэйл болгоно. firestore.rules нь
  /// `phone + '@silkroad.app'`-ийг шалгадаг тул яг ижил байх ёстой.
  static const emailDomain = 'silkroad.app';

  static String phoneToEmail(String phone) => '${phone.trim()}@$emailDomain';
}
