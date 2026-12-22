import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'mascot.dart';

/// Загвар: «Төлөв · Хоосон».
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.title,
    this.message,
    this.mascot = Mascot.sleep,
    this.action,
  });

  final String title;
  final String? message;
  final Mascot mascot;

  /// Жишээ нь «Ачаа нэмэх» товч.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MascotImage(mascot, size: 180),
            const SizedBox(height: 24),
            Text(title, style: AppText.section, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 12),
              Text(
                message!,
                style: AppText.subtitle,
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 28), action!],
          ],
        ),
      ),
    );
  }
}
