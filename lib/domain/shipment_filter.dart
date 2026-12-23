import 'models/shipment.dart';
import 'models/shipment_status.dart';

/// Админы жагсаалтын шүүлт: төлөв, хайлт (трак код / утас / нэр), хугацаа.
///
/// Flutter-ээс хамааралгүй цэвэр класс тул unit тестээр шууд шалгана.
class ShipmentFilter {
  const ShipmentFilter({this.status, this.query = '', this.from, this.to});

  /// `null` бол бүх төлөв.
  final ShipmentStatus? status;

  /// Хайлтын текст. Хоосон бол хайлтгүй.
  final String query;

  /// Бүртгэгдсэн огнооны муж (өдрөөр, хоёр тал нь орно). `null` бол хязгааргүй.
  final DateTime? from;
  final DateTime? to;

  bool get hasDateRange => from != null || to != null;

  bool get isActive =>
      status != null || query.trim().isNotEmpty || hasDateRange;

  /// Бүх нөхцөл.
  bool matches(Shipment s) =>
      (status == null || s.status == status) && matchesExceptStatus(s);

  /// Төлвөөс бусад нөхцөл. Төлвийн чип дээрх тоог үүгээр тоолно: «Тээвэрлэж 7»
  /// нь тухайн хугацаа, хайлтад таарах ачааны тоо (сонгосон төлвөөс үл хамаарна).
  bool matchesExceptStatus(Shipment s) => _matchesQuery(s) && _matchesDate(s);

  bool _matchesQuery(Shipment s) {
    final q = _normalize(query);
    if (q.isEmpty) return true;
    return _normalize(s.trackingCode).contains(q) ||
        _normalize(s.ownerPhone ?? '').contains(q) ||
        _normalize(s.ownerName ?? '').contains(q);
  }

  bool _matchesDate(Shipment s) {
    final day = _day(s.createdAt);
    if (from != null && day.isBefore(_day(from!))) return false;
    if (to != null && day.isAfter(_day(to!))) return false;
    return true;
  }

  /// «yt 2026» ба «YT2026» адил: зай хасаад жижиг үсгээр.
  static String _normalize(String v) =>
      v.toLowerCase().replaceAll(RegExp(r'\s+'), '');

  static DateTime _day(DateTime t) {
    final l = t.toLocal();
    return DateTime(l.year, l.month, l.day);
  }

  ShipmentFilter withStatus(ShipmentStatus? status) =>
      ShipmentFilter(status: status, query: query, from: from, to: to);

  ShipmentFilter withQuery(String query) =>
      ShipmentFilter(status: status, query: query, from: from, to: to);

  ShipmentFilter withDateRange(DateTime? from, DateTime? to) =>
      ShipmentFilter(status: status, query: query, from: from, to: to);
}
