import 'package:material_ui/material_ui.dart';

/// Хадгалсан session сэргээгдэх хооронд харагдана. Дуусмагц router
/// автоматаар login эсвэл ролийн нүүр рүү шилжүүлнэ.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.primary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Silk Road Cargo',
                style: TextStyle(
                  color: scheme.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                'Таны ачаа\nаян замдаа',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: scheme.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              CircularProgressIndicator(color: scheme.onPrimary),
            ],
          ),
        ),
      ),
    );
  }
}
