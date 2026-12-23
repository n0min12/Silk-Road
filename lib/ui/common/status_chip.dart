import 'package:material_ui/material_ui.dart';

import '../../domain/models/shipment_status.dart';
import '../theme/app_theme.dart';

/// Төлвийн өнгөт цэгтэй шошго: «● Тээвэрлэж байна».
///
/// [count] өгвөл шүүлтүүрийн чип болно: богино нэртэй («● Тээвэрлэж 7»),
/// [selected] үед хар.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.status,
    this.count,
    this.selected = false,
    this.onTap,
    this.background = AppColors.background,
  });

  final ShipmentStatus status;
  final int? count;
  final bool selected;
  final VoidCallback? onTap;

  /// Сонгогдоогүй үеийн дэвсгэр. Цагаан карт дээр саарал байна.
  final Color background;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.text;
    final dot = AppColors.status(status);
    final text = count == null ? status.label : '${status.shortLabel} $count';

    return Material(
      color: selected ? AppColors.text : background,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  // Хар чип дээр «Олгосон»-ы хар цэг харагдахгүй тул цагаан.
                  color: selected && status == ShipmentStatus.delivered
                      ? Colors.white
                      : dot,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
