import 'package:material_ui/material_ui.dart';

/// Загварын сан → «04 / Илгээмжийн дүр».
enum Mascot {
  /// Мэндэлж байна: splash, нэвтрэх.
  wave,

  /// Унтаж байна: хоосон төлөв.
  sleep,

  /// Гайхаж байна: алдааны төлөв.
  confused,

  /// Нисэж байна: тээвэрлэж буй ачаа.
  fly;

  String get asset => 'assets/mascot/$name.png';
}

class MascotImage extends StatelessWidget {
  const MascotImage(this.mascot, {super.key, this.size = 160});

  final Mascot mascot;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      mascot.asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      // Зураг ачаалагдаагүй ч дэлгэц эвдрэхгүй.
      errorBuilder: (_, _, _) => SizedBox.square(
        dimension: size,
        child: Icon(
          Icons.inventory_2_rounded,
          size: size * 0.5,
          color: const Color(0xFFC89B6D),
        ),
      ),
    );
  }
}
