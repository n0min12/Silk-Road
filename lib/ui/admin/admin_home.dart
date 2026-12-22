import 'package:material_ui/material_ui.dart';

import '../../domain/models/shipment.dart';
import '../../domain/models/shipment_status.dart';
import '../common/app_widgets.dart';
import '../common/empty_view.dart';
import '../common/profile_view.dart';
import '../common/status_chip.dart';
import '../shipment/shipment_card.dart';
import '../theme/app_theme.dart';

/// Загвар: «07 · Бүх ачаа». Төлвөөр шүүх, трак код/утсаар хайх.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  // TODO (өдөр 4): AdminShipmentsProvider-оос авна.
  final List<Shipment> _shipments = const [];

  ShipmentStatus? _filter;
  String _query = '';

  List<Shipment> get _visible {
    final q = _query.trim().toLowerCase();
    return _shipments.where((s) {
      if (_filter != null && s.status != _filter) return false;
      if (q.isEmpty) return true;
      return s.trackingCode.toLowerCase().contains(q) ||
          (s.ownerPhone?.contains(q) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final counts = {
      for (final status in ShipmentStatus.values)
        status: _shipments.where((s) => s.status == status).length,
    };
    final visible = _visible;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              sliver: SliverList.list(
                children: [
                  TopBar(
                    leading: MenuPillButton(
                      onPressed: () => ProfileView.showSheet(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ScreenHeading(
                    title: 'Бүх ачаа',
                    subtitle: '${_shipments.length} ачаа',
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 6,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final status in ShipmentStatus.values)
                        StatusChip(
                          status: status,
                          count: counts[status],
                          selected: _filter == status,
                          background: AppColors.card,
                          onTap: () => setState(
                            () => _filter = _filter == status ? null : status,
                          ),
                        ),
                    ],
                  ),
                  if (_shipments.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _StatusOverview(shipments: _shipments),
                  ],
                  const SizedBox(height: 16),
                  TextField(
                    onChanged: (v) => setState(() => _query = v),
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      hintText: 'Трак код эсвэл утсаар хайх',
                      suffixIcon: Icon(Icons.search_rounded, size: 20),
                    ),
                  ),
                  const SectionTitle('Илгээмжүүд'),
                ],
              ),
            ),
            if (visible.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyView(
                  title: _shipments.isEmpty ? 'Ачаа алга байна' : 'Олдсонгүй',
                  message: _shipments.isEmpty
                      ? 'Хэрэглэгчид ачаа бүртгэмэгц энд харагдана.'
                      : 'Шүүлтүүр эсвэл хайлтаа өөрчилнө үү.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList.separated(
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  // TODO (өдөр 4): админы дэлгэрэнгүй (08) рүү шилжинэ.
                  itemBuilder: (_, i) => ShipmentCard(
                    shipment: visible[i],
                    showOwner: true,
                    onTap: () {},
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// «Төлөвийн тойм»: ачаа бүр төлвийнхөө өнгөөр нэг бөмбөлөг.
class _StatusOverview extends StatelessWidget {
  const _StatusOverview({required this.shipments});

  final List<Shipment> shipments;

  @override
  Widget build(BuildContext context) {
    final sorted = [...shipments]
      ..sort((a, b) => a.status.index.compareTo(b.status.index));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Төлөвийн тойм', style: AppText.caption),
          const SizedBox(height: 12),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final s in sorted)
                Tooltip(
                  message: '${s.trackingCode} · ${s.status.label}',
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.status(s.status),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
