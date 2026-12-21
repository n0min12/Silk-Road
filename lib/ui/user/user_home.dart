import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/auth_provider.dart';
import '../common/empty_view.dart';

// TODO (өдөр 3): Ачааны жагсаалт, нийт төлбөр, ачаа нэмэх.
class UserHomeScreen extends StatelessWidget {
  const UserHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    // Гарах үед router login руу шилжихээс өмнө нэг удаа дахин зурагдаж магадгүй.
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(
        title: Text('${user.name}  ·  ${user.phone}'),
        actions: [
          IconButton(
            tooltip: 'Гарах',
            icon: const Icon(Icons.logout),
            onPressed: auth.logout,
          ),
        ],
      ),
      body: const EmptyView(
        title: 'Ачаа бүртгэгдээгүй байна',
        message: 'Эхний ачаагаа бүртгээрэй.',
      ),
    );
  }
}
