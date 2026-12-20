import 'shipment_status.dart';

/// `shipments` хүснэгтийн мөр.
class Shipment {
  const Shipment({
    required this.id,
    required this.ownerId,
    required this.trackingCode,
    required this.description,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.weightKg,
    this.priceMnt,
    this.ownerName,
    this.ownerPhone,
  });

  final int id;
  final int ownerId;
  final String trackingCode;
  final String description;

  /// `null` бол жинлээгүй.
  final double? weightKg;

  /// `null` бол жинлээгүй (үнэ тооцогдоогүй).
  final int? priceMnt;

  final ShipmentStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Админы жагсаалтад `users`-тэй JOIN хийхэд л бөглөгдөнө.
  final String? ownerName;
  final String? ownerPhone;

  bool get isWeighed => weightKg != null;

  /// Ачаа олгогдоогүй бөгөөд үнэ тооцогдсон бол төлөгдөөгүйд тооцно.
  bool get isUnpaid => priceMnt != null && status != ShipmentStatus.delivered;

  factory Shipment.fromMap(Map<String, Object?> map) => Shipment(
    id: map['id'] as int,
    ownerId: map['owner_id'] as int,
    trackingCode: map['tracking_code'] as String,
    description: map['description'] as String,
    weightKg: (map['weight_kg'] as num?)?.toDouble(),
    priceMnt: map['price_mnt'] as int?,
    status: ShipmentStatus.fromDb(map['status'] as String),
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
    ownerName: map['owner_name'] as String?,
    ownerPhone: map['owner_phone'] as String?,
  );

  /// Зөвхөн `shipments` хүснэгтийн баганууд (JOIN-ий талбаргүй).
  Map<String, Object?> toMap() => {
    'id': id,
    'owner_id': ownerId,
    'tracking_code': trackingCode,
    'description': description,
    'weight_kg': weightKg,
    'price_mnt': priceMnt,
    'status': status.dbValue,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  Shipment copyWith({
    String? trackingCode,
    String? description,
    double? weightKg,
    int? priceMnt,
    ShipmentStatus? status,
    DateTime? updatedAt,
  }) => Shipment(
    id: id,
    ownerId: ownerId,
    trackingCode: trackingCode ?? this.trackingCode,
    description: description ?? this.description,
    weightKg: weightKg ?? this.weightKg,
    priceMnt: priceMnt ?? this.priceMnt,
    status: status ?? this.status,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    ownerName: ownerName,
    ownerPhone: ownerPhone,
  );
}
