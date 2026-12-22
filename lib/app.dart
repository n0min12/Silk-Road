import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'router/app_router.dart';
import 'state/auth_provider.dart';
import 'ui/theme/app_theme.dart';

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
    return MaterialApp.router(
      title: 'Silk Road Cargo',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      theme: buildAppTheme(),
    );
  }
}
