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
  static String weight(double kg) => '${weightValue(kg)} кг';

  /// Нэгжгүй: 2.5 → «2.5», 3.0 → «3», 1.25 → «1.25». Талбарт бөглөхөд.
  static String weightValue(double kg) => kg == kg.roundToDouble()
      ? kg.toInt().toString()
      : kg.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');

  /// «2026-12-18 09:30».
  static String dateTime(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    final l = t.toLocal();
    return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
  }

  /// Хугацааны шүүлтүүрийн товч: «12-р сар 15–21», «11-р сар 28 – 12-р сар 3»,
  /// нэг өдөр бол «12-р сар 15». Он нь өөр бол урд нь нэмнэ: «2025 12-р сар 15–21».
  static String dateRange(DateTime from, DateTime to, {DateTime? now}) {
    String md(DateTime d) => '${d.month}-р сар ${d.day}';
    final year = from.year != (now ?? DateTime.now()).year
        ? '${from.year} '
        : '';
    if (from.year == to.year && from.month == to.month) {
      return from.day == to.day
          ? '$year${md(from)}'
          : '$year${md(from)}–${to.day}';
    }
    return '$year${md(from)} – ${md(to)}';
  }
}
