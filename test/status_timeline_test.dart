import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:silk_road/domain/models/shipment_status.dart';
import 'package:silk_road/domain/models/status_history.dart';
import 'package:silk_road/ui/shipment/status_timeline.dart';

void main() {
  testWidgets('хүрсэн төлөвт огноо, одоогийнх дээр «Одоогийн»', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatusTimeline(
            current: ShipmentStatus.atWarehouse,
            history: [
              StatusHistory(
                id: 1,
                shipmentId: 1,
                status: ShipmentStatus.registered,
                changedAt: DateTime(2026, 12, 18, 9, 30),
              ),
              StatusHistory(
                id: 2,
                shipmentId: 1,
                status: ShipmentStatus.atWarehouse,
                changedAt: DateTime(2026, 12, 20, 11, 20),
              ),
            ],
          ),
        ),
      ),
    );

    // 5 алхам бүгд харагдана.
    for (final s in ShipmentStatus.values) {
      expect(find.text(s.label), findsOneWidget);
    }
    expect(find.text('2026-12-18 09:30'), findsOneWidget);
    expect(find.text('2026-12-20 11:20'), findsOneWidget);
    expect(find.text('Одоогийн'), findsOneWidget);
  });
}
