/// Мөнгө, жин, огнооны дэлгэцийн формат.
abstract final class Formatters {
  /// 13702 → «13,702₮».
  static String money(int mnt) {
    final digits = mnt.abs().toString();
    final buf = StringBuffer(mnt < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return '$buf₮';
  }

  /// 2.5 → «2.5 кг», 3.0 → «3 кг».
  static String weight(double kg) {
    final text = kg == kg.roundToDouble()
        ? kg.toInt().toString()
        : kg.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
    return '$text кг';
  }

  /// «2026-12-18 09:30».
  static String dateTime(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    final l = t.toLocal();
    return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
  }
}
