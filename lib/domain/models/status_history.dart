import 'shipment_status.dart';

/// `status_history` хүснэгтийн мөр: ачаа тухайн төлөвт хэзээ орсныг хадгална.
class StatusHistory {
  const StatusHistory({
    required this.id,
    required this.shipmentId,
    required this.status,
    required this.changedAt,
  });

  final int id;
  final int shipmentId;
  final ShipmentStatus status;
  final DateTime changedAt;

  factory StatusHistory.fromMap(Map<String, Object?> map) => StatusHistory(
    id: map['id'] as int,
    shipmentId: map['shipment_id'] as int,
    status: ShipmentStatus.fromDb(map['status'] as String),
    changedAt: DateTime.parse(map['changed_at'] as String),
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'shipment_id': shipmentId,
    'status': status.dbValue,
    'changed_at': changedAt.toIso8601String(),
  };
}
