/// Ачааны хүргэлтийн явц. Дараалал нь тогтмол: зөвхөн дараагийн төлөв рүү шилжинэ.
enum ShipmentStatus {
  registered('registered', 'Бүртгүүлсэн'),
  atWarehouse('at_warehouse', 'Агуулахад ирсэн'),
  inTransit('in_transit', 'Тээвэрлэж байна'),
  arrivedUb('arrived_ub', 'УБ-д ирсэн'),
  delivered('delivered', 'Олгосон');

  const ShipmentStatus(this.dbValue, this.label);

  /// `shipments.status`, `status_history.status` баганад хадгалагдах утга.
  final String dbValue;

  /// Дэлгэц дээр харагдах нэр.
  final String label;

  /// Дараагийн төлөв. Сүүлийн төлөв (Олгосон) бол `null`.
  ShipmentStatus? get next =>
      index + 1 < values.length ? values[index + 1] : null;

  bool get isFinal => next == null;

  static ShipmentStatus fromDb(String value) => values.firstWhere(
    (s) => s.dbValue == value,
    orElse: () => throw ArgumentError.value(value, 'status', 'Unknown status'),
  );
}
