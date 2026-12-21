import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'router/app_router.dart';
import 'state/auth_provider.dart';

/// Загварын заавраас (lib/doc/cargo_sketch.png).
abstract final class AppColors {
  static const blue = Color(0xFF2B45B5);
  static const paper = Color(0xFFEDECE8);
  static const card = Color(0xFFFFFFFF);
}

class CargoApp extends StatefulWidget {
  const CargoApp({super.key});

  @override
  State<CargoApp> createState() => _CargoAppState();
}

class _CargoAppState extends State<CargoApp> {
  // Router-ийг нэг л удаа үүсгэнэ: build бүрт шинээр үүсгэвэл навигаци алдагдана.
  late final GoRouter _router = createRouter(context.read<AuthProvider>());

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      primary: AppColors.blue,
      surface: AppColors.paper,
    );
    const radius = BorderRadius.all(Radius.circular(12));

    return MaterialApp.router(
      title: 'Silk Road Cargo',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      theme: ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: AppColors.paper,
        appBarTheme: const AppBarTheme(backgroundColor: AppColors.paper),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: AppColors.card,
          border: OutlineInputBorder(borderRadius: radius),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
          ),
        ),
      ),
    );
  }
}
