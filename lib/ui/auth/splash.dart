import 'package:material_ui/material_ui.dart';

import '../common/mascot.dart';
import '../theme/app_theme.dart';

/// Загвар: «01 · Эхлэл». Хадгалсан session сэргээгдэх хооронд харагдана.
/// Дуусмагц router автоматаар login эсвэл ролийн нүүр рүү шилжүүлнэ.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.card,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MascotImage(Mascot.wave, size: 220),
              SizedBox(height: 28),
              Text('SILK ROAD', style: AppText.logo),
              SizedBox(height: 8),
              Text('Таны ачаа замдаа', style: AppText.subtitle),
              SizedBox(height: 28),
              SizedBox(
                width: 36,
                child: ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(2)),
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    color: AppColors.arrivedUb,
                    backgroundColor: AppColors.tile,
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
