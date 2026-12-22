import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../domain/models/shipment_status.dart';
import '../../domain/models/status_history.dart';
import '../common/app_widgets.dart';
import '../theme/app_theme.dart';

/// Загвар: «Хүргэлтийн явц». Бүх төлвийг дарааллаар нь харуулж, хүрсэн
/// төлөвт огноо, одоогийн төлөвт «Одоогийн» шошго тавина.
class StatusTimeline extends StatelessWidget {
  const StatusTimeline({
    super.key,
    required this.current,
    this.history = const [],
  });

  final ShipmentStatus current;
  final List<StatusHistory> history;

  @override
  Widget build(BuildContext context) {
    final reachedAt = {for (final h in history) h.status: h.changedAt};
    const steps = ShipmentStatus.values;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        children: [
          for (final s in steps)
            _Step(
              status: s,
              reached: s.index <= current.index,
              isCurrent: s == current,
              isLast: s == steps.last,
              at: reachedAt[s],
            ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.status,
    required this.reached,
    required this.isCurrent,
    required this.isLast,
    this.at,
  });

  final ShipmentStatus status;
  final bool reached;
  final bool isCurrent;
  final bool isLast;
  final DateTime? at;

  @override
  Widget build(BuildContext context) {
    final color = reached ? AppColors.status(status) : AppColors.tile;
    final dotSize = isCurrent ? 14.0 : 10.0;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Container(
                  width: dotSize,
                  height: dotSize,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: reached
                        ? null
                        : Border.all(color: const Color(0xFFD5D5D5), width: 2),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppColors.tile,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.label,
                    style: AppText.label.copyWith(
                      fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w500,
                      color: reached ? AppColors.text : AppColors.subtext,
                    ),
                  ),
                  if (at != null) ...[
                    const SizedBox(height: 2),
                    Text(Formatters.dateTime(at!), style: AppText.caption),
                  ],
                ],
              ),
            ),
          ),
          if (isCurrent)
            Align(
              alignment: Alignment.topRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: const ShapeDecoration(
                  color: AppColors.background,
                  shape: StadiumBorder(),
                ),
                child: Text(
                  'Одоогийн',
                  style: AppText.caption.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
