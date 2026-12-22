import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/auth_provider.dart';
import '../theme/app_theme.dart';
import 'app_widgets.dart';

/// Хэрэглэгчийн мэдээлэл ба «Гарах». «Цэс» товч болон профайл табд хэрэглэнэ.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  /// «Цэс» товч дарахад доороос гарч ирэх хуудас.
  static Future<void> showSheet(BuildContext context) => showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.background,
    showDragHandle: true,
    builder: (_) => const SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: ProfileView(),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    if (user == null) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.tile,
                  shape: BoxShape.circle,
                ),
                child: const Text('🧑', style: TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: AppText.label.copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 2),
                    Text(user.phone, style: AppText.caption),
                  ],
                ),
              ),
              if (user.isAdmin)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: const ShapeDecoration(
                    color: AppColors.text,
                    shape: StadiumBorder(),
                  ),
                  child: Text(
                    'Админ',
                    style: AppText.caption.copyWith(color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          style: AppButtons.danger,
          onPressed: () {
            // Хуудас нээлттэй байвал хаана; router login руу өөрөө шилжүүлнэ.
            Navigator.of(context).popUntil((r) => r is! PopupRoute);
            auth.logout();
          },
          child: const Text('Гарах'),
        ),
      ],
    );
  }
}
