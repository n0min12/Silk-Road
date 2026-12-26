import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../domain/models/shipment.dart';
import '../../domain/models/shipment_status.dart';
import '../../router/app_router.dart';
import '../../state/auth_provider.dart';
import '../../state/user_shipments_provider.dart';
import '../common/app_bottom_nav.dart';
import '../common/app_widgets.dart';
import '../common/empty_view.dart';
import '../common/error_view.dart';
import '../common/loading_view.dart';
import '../common/mascot.dart';
import '../common/profile_view.dart';
import '../shipment/shipment_card.dart';
import '../theme/app_theme.dart';

const _navItems = [
  AppNavItem(emoji: '📦', label: 'Миний ачаа'),
  AppNavItem(emoji: '📍', label: 'Байршил'),
  AppNavItem(emoji: '🧑', label: 'Профайл'),
];

/// Загвар: «04 · Миний ачаа» (+ «Төлөв · Хоосон»).
class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    // Гарах үед router login руу шилжихээс өмнө нэг удаа дахин зурагдаж магадгүй.
    if (user == null) return const SizedBox.shrink();

    final body = switch (_tab) {
      0 => _ShipmentsTab(greeting: 'Сайн уу, ${user.name}'),
      1 => const EmptyView(
        title: 'Тун удахгүй',
        message: 'Агуулахын хаяг, байршил энд харагдана.',
        mascot: Mascot.fly,
      ),
      _ => const _ProfileTab(),
    };

    return Scaffold(
      body: SafeArea(bottom: false, child: body),
      bottomNavigationBar: AppBottomNav(
        items: _navItems,
        index: _tab,
        onChanged: (i) => setState(() => _tab = i),
      ),
    );
  }
}

class _ShipmentsTab extends StatelessWidget {
  const _ShipmentsTab({required this.greeting});

  final String greeting;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UserShipmentsProvider>();
    final shipments = provider.shipments;
    void onAdd() => context.push(Routes.newShipment);

    final header = Column(
      children: [
        TopBar(
          leading: MenuPillButton(
            onPressed: () => ProfileView.showSheet(context),
          ),
        ),
        const SizedBox(height: 12),
        ScreenHeading(title: 'Миний ачаа', subtitle: greeting),
      ],
    );

    // Ачаалж байгаа, алдаа, хоосон: толгой хэсэг + төлвийн дэлгэц.
    Widget? state;
    if (provider.initialLoading) {
      state = const Padding(
        padding: EdgeInsets.only(top: 28),
        child: LoadingView(rows: 3),
      );
    } else if (provider.error != null && shipments.isEmpty) {
      state = ErrorView(message: provider.error!, onRetry: provider.refresh);
    } else if (shipments.isEmpty) {
      state = EmptyView(
        title: 'Ачаа бүртгэгдээгүй байна',
        message: 'Шинэ ачаа нэмээд хүргэлтээ хянаарай.',
        action: FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(180, 50)),
          onPressed: onAdd,
          child: const Text('Ачаа нэмэх'),
        ),
      );
    }
    if (state != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: Column(
          children: [
            header,
            Expanded(child: state),
          ],
        ),
      );
    }

    return Stack(
      children: [
        RefreshIndicator(
          color: AppColors.text,
          onRefresh: provider.refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            children: [
              header,
              const SizedBox(height: 20),
              _Overview(shipments: shipments),
              const SectionTitle('Ачааны жагсаалт'),
              for (final s in shipments)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ShipmentCard(
                    shipment: s,
                    onTap: () => context.push(Routes.shipment(s.id)),
                  ),
                ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 16,
          child: Center(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 46),
                padding: const EdgeInsets.symmetric(horizontal: 22),
              ),
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Ачаа нэмэх'),
            ),
          ),
        ),
      ],
    );
  }
}

/// Дөрвөн хавтан: нийт ачаа, төлөх дүн, замдаа, УБ-д ирсэн.
class _Overview extends StatelessWidget {
  const _Overview({required this.shipments});

  final List<Shipment> shipments;

  @override
  Widget build(BuildContext context) {
    final unpaid = shipments
        .where((s) => s.isUnpaid)
        .fold<int>(0, (sum, s) => sum + s.priceMnt!);
    final inTransit = shipments
        .where((s) => s.status == ShipmentStatus.inTransit)
        .length;
    final arrived = shipments
        .where((s) => s.status == ShipmentStatus.arrivedUb)
        .length;

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatTile(
                  label: 'Нийт ачаа',
                  value: '${shipments.length}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'Төлөх дүн',
                  value: Formatters.money(unpaid),
                  caption: 'Төлөгдөөгүй',
                  valueStyle: AppText.stat.copyWith(fontSize: 20),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Загварын өндөр 110; фонт томруулсан үед текстээ багтаан өндөрсөнө.
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 110),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: AppCard(
                    color: AppColors.inTransit,
                    padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
                    child: Stack(
                      children: [
                        Text(
                          '$inTransit ачаа\nзамдаа',
                          style: AppText.label.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            height: 1.15,
                          ),
                        ),
                        const Align(
                          alignment: Alignment.bottomRight,
                          child: MascotImage(Mascot.fly, size: 64),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppCard(
                    color: AppColors.arrivedUb,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('$arrived', style: AppText.stat),
                            const Spacer(),
                            const Icon(Icons.chevron_right_rounded, size: 18),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          'ачаа УБ-д ирсэн\n— авахад бэлэн',
                          style: AppText.caption.copyWith(
                            color: AppColors.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
      children: const [
        ScreenHeading(title: 'Профайл'),
        SizedBox(height: 28),
        ProfileView(),
      ],
    );
  }
}
