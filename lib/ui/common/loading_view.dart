import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_widgets.dart';

/// Загвар: «Төлөв · Уншиж байна» — жагсаалтын саарал дүрс.
class LoadingView extends StatelessWidget {
  const LoadingView({
    super.key,
    this.message = 'Уншиж байна...',
    this.rows = 4,
  });

  final String message;
  final int rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < rows; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: _SkeletonCard(),
          ),
        const SizedBox(height: 12),
        Text(message, style: AppText.caption),
      ],
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBar(width: 150, height: 12),
          SizedBox(height: 10),
          SkeletonBar(width: 90),
          SizedBox(height: 14),
          Row(
            children: [
              SkeletonBar(width: 110, height: 14),
              Spacer(),
              SkeletonBar(width: 50),
            ],
          ),
        ],
      ),
    );
  }
}
