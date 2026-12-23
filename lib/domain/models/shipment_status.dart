/// Ачааны хүргэлтийн явц. Дараалал нь тогтмол: зөвхөн дараагийн төлөв рүү шилжинэ.
enum ShipmentStatus {
  registered('registered', 'Бүртгүүлсэн', 'Бүртгүүлсэн'),
  atWarehouse('at_warehouse', 'Агуулахад ирсэн', 'Агуулахад'),
  inTransit('in_transit', 'Тээвэрлэж байна', 'Тээвэрлэж'),
  arrivedUb('arrived_ub', 'УБ-д ирсэн', 'УБ-д'),
  delivered('delivered', 'Олгосон', 'Олгосон');

  const ShipmentStatus(this.dbValue, this.label, this.shortLabel);

  /// `shipments.status`, `status_history.status` баганад хадгалагдах утга.
  final String dbValue;

  /// Дэлгэц дээр харагдах нэр.
  final String label;

  /// Шүүлтүүрийн чип дээрх богино нэр: «Тээвэрлэж 7».
  final String shortLabel;

  /// Дараагийн төлөв. Сүүлийн төлөв (Олгосон) бол `null`.
  ShipmentStatus? get next =>
      index + 1 < values.length ? values[index + 1] : null;

  bool get isFinal => next == null;

  static ShipmentStatus fromDb(String value) => values.firstWhere(
    (s) => s.dbValue == value,
    orElse: () => throw ArgumentError.value(value, 'status', 'Unknown status'),
  );
}
