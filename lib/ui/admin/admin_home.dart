import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/auth_provider.dart';
import '../common/empty_view.dart';

// TODO (өдөр 4): Бүх ачаа, хайлт, төлвөөр шүүх, төлөв тус бүрийн тоо.
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Удирдлага'),
        actions: [
          IconButton(
            tooltip: 'Гарах',
            icon: const Icon(Icons.logout),
            onPressed: auth.logout,
          ),
        ],
      ),
      body: const EmptyView(title: 'Бүх ачаа', message: 'Ачаа алга байна.'),
    );
  }
}
