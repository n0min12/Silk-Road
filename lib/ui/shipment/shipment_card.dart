import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../domain/models/shipment.dart';
import '../common/app_widgets.dart';
import '../common/status_chip.dart';
import '../theme/app_theme.dart';

/// Жагсаалтын карт.
///
/// Хэрэглэгчийн хувилбар (04): трак код, тайлбар, төлөв, үнэ.
/// Админы хувилбар (07, [showOwner]): эзэмшигч, утас, трак код, жин · үнэ.
class ShipmentCard extends StatelessWidget {
  const ShipmentCard({
    super.key,
    required this.shipment,
    this.onTap,
    this.showOwner = false,
  });

  final Shipment shipment;
  final VoidCallback? onTap;
  final bool showOwner;

  @override
  Widget build(BuildContext context) {
    final s = shipment;
    final chip = StatusChip(status: s.status);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: showOwner ? _admin(s, chip) : _user(s, chip),
    );
  }

  Widget _user(Shipment s, Widget chip) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(child: Text(s.trackingCode, style: AppText.label)),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.subtext,
          ),
        ],
      ),
      const SizedBox(height: 2),
      Text(
        s.description,
        style: AppText.caption,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      const SizedBox(height: 10),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: chip),
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 4),
            child: s.priceMnt != null
                ? Text(Formatters.money(s.priceMnt!), style: AppText.label)
                : const Text('Жинлээгүй', style: AppText.caption),
          ),
        ],
      ),
    ],
  );

  Widget _admin(Shipment s, Widget chip) {
    final details = [
      if (s.weightKg != null) Formatters.weight(s.weightKg!),
      if (s.priceMnt != null) Formatters.money(s.priceMnt!),
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(s.ownerName ?? '—', style: AppText.label)),
            if (s.ownerPhone != null)
              Text(s.ownerPhone!, style: AppText.caption),
          ],
        ),
        const SizedBox(height: 2),
        Text(s.trackingCode, style: AppText.caption),
        const SizedBox(height: 8),
        // Нарийн дэлгэц, том фонтод чип ба «2.5 кг · 7,500₮» хоёул
        // багтахгүй бол чипийн текст «…» болж товчлогдоно.
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: chip),
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                details.isEmpty ? 'Жинлээгүй' : details,
                style: AppText.caption.copyWith(color: AppColors.text),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
