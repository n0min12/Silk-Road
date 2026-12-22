import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'mascot.dart';

/// Загвар: «Төлөв · Алдаа».
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MascotImage(Mascot.confused, size: 180),
            const SizedBox(height: 24),
            const Text('Алдаа гарлаа', style: AppText.section),
            const SizedBox(height: 12),
            Text(message, style: AppText.subtitle, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 28),
              FilledButton(
                style: AppButtons.secondary.copyWith(
                  minimumSize: const WidgetStatePropertyAll(Size(180, 48)),
                ),
                onPressed: onRetry,
                child: const Text('Дахин оролдох'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
