import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Цагаан дугуй товч: буцах, хайх.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Дэлгэцийн зүүн дээд буланд байрлах «буцах» товч.
  const CircleIconButton.back({super.key, required this.onPressed})
    : icon = Icons.chevron_left_rounded,
      tooltip = 'Буцах';

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, size: 20, color: AppColors.text),
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

/// «≡ Цэс» товч.
class MenuPillButton extends StatelessWidget {
  const MenuPillButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.menu_rounded, size: 18, color: AppColors.text),
              SizedBox(width: 6),
              Text('Цэс', style: AppText.label),
            ],
          ),
        ),
      ),
    );
  }
}

/// Дэлгэцийн дээд мөр: зүүн талд [leading], баруун талд [trailing].
class TopBar extends StatelessWidget {
  const TopBar({super.key, this.leading, this.trailing});

  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(children: [?leading, const Spacer(), ?trailing]),
    );
  }
}

/// «МИНИЙ АЧАА / Сайн уу, …» маягийн төвлөрсөн гарчиг.
class ScreenHeading extends StatelessWidget {
  const ScreenHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.style = AppText.screenTitle,
    this.singleLine = false,
  });

  final String title;
  final String? subtitle;
  final TextStyle style;

  /// Трак код шиг дундуураа таслагдаж болохгүй гарчиг: багтахгүй бол
  /// хоёр мөр болохын оронд жижгэрнэ («AB2026122012345678XX» 20 тэмдэгт).
  final bool singleLine;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      title.toUpperCase(),
      style: style,
      textAlign: TextAlign.center,
      maxLines: singleLine ? 1 : null,
    );
    return Column(
      children: [
        if (singleLine) FittedBox(fit: BoxFit.scaleDown, child: text) else text,
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(subtitle!, style: AppText.subtitle, textAlign: TextAlign.center),
        ],
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(
        children: [
          Expanded(child: Text(text, style: AppText.section)),
          ?trailing,
        ],
      ),
    );
  }
}

/// Цагаан, бөөрөнхий булантай карт.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.color = AppColors.card,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: AppRadius.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Саарал статистикийн хавтан: «Нийт ачаа 7», «Жин 2.5 кг».
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.valueStyle = AppText.stat,
  });

  final String label;
  final String value;
  final String? caption;
  final TextStyle valueStyle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.tile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.caption),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: valueStyle),
          ),
          if (caption != null) ...[
            const SizedBox(height: 4),
            Text(caption!, style: AppText.caption),
          ],
        ],
      ),
    );
  }
}

/// Ачаалж байх үеийн саарал дүрс.
class SkeletonBar extends StatelessWidget {
  const SkeletonBar({super.key, required this.width, this.height = 10});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.tile,
        borderRadius: BorderRadius.circular(height),
      ),
    );
  }
}
