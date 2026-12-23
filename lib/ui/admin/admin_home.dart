import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../domain/models/shipment.dart';
import '../../domain/models/shipment_status.dart';
import '../../router/app_router.dart';
import '../../state/admin_shipments_provider.dart';
import '../common/app_widgets.dart';
import '../common/empty_view.dart';
import '../common/error_view.dart';
import '../common/loading_view.dart';
import '../common/profile_view.dart';
import '../common/status_chip.dart';
import '../shipment/shipment_card.dart';
import '../theme/app_theme.dart';

/// Загвар: «07 · Бүх ачаа». Төлөв, хугацаагаар шүүх, трак код/утсаар хайх.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  // Хайлтын текст provider-т хадгалагдана; дэлгэц дахин үүсэхэд сэргээнэ.
  late final _search = TextEditingController(
    text: context.read<AdminShipmentsProvider>().filter.query,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearFilters(AdminShipmentsProvider provider) {
    _search.clear();
    provider.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminShipmentsProvider>();
    final filter = provider.filter;

    final header = Column(
      children: [
        TopBar(
          leading: MenuPillButton(
            onPressed: () => ProfileView.showSheet(context),
          ),
          trailing: const _DateRangeButton(),
        ),
        const SizedBox(height: 12),
        ScreenHeading(title: 'Бүх ачаа', subtitle: '${provider.total} ачаа'),
      ],
    );

    // Ачаалж байгаа, алдаа, огт ачаагүй: толгой хэсэг + төлвийн дэлгэц.
    Widget? state;
    if (provider.initialLoading) {
      state = const Padding(
        padding: EdgeInsets.only(top: 28),
        child: LoadingView(rows: 3),
      );
    } else if (provider.error != null && provider.shipments.isEmpty) {
      state = ErrorView(message: provider.error!, onRetry: provider.refresh);
    } else if (provider.shipments.isEmpty) {
      state = const EmptyView(
        title: 'Ачаа алга байна',
        message: 'Хэрэглэгчид ачаа бүртгэмэгц энд харагдана.',
      );
    }
    if (state != null) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(
              children: [
                header,
                Expanded(child: state),
              ],
            ),
          ),
        ),
      );
    }

    final counts = provider.counts;
    final inScope = provider.inScope;
    final visible = provider.visible;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.text,
          onRefresh: provider.refresh,
          child: CustomScrollView(
            // Жагсаалт богино байсан ч доош татаж шинэчилнэ.
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                sliver: SliverList.list(
                  children: [
                    header,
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
                            selected: filter.status == status,
                            background: AppColors.card,
                            onTap: () => provider.toggleStatus(status),
                          ),
                      ],
                    ),
                    if (inScope.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _StatusOverview(shipments: inScope),
                    ],
                    const SizedBox(height: 16),
                    TextField(
                      controller: _search,
                      onChanged: provider.setQuery,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Трак код эсвэл утсаар хайх',
                        suffixIcon: _search.text.isEmpty
                            ? const Icon(Icons.search_rounded, size: 20)
                            : IconButton(
                                tooltip: 'Арилгах',
                                icon: const Icon(Icons.close_rounded, size: 20),
                                onPressed: () {
                                  _search.clear();
                                  provider.setQuery('');
                                },
                              ),
                      ),
                    ),
                    SectionTitle(
                      'Илгээмжүүд',
                      trailing: filter.isActive
                          ? Text(
                              '${visible.length} / ${provider.total}',
                              style: AppText.caption,
                            )
                          : null,
                    ),
                  ],
                ),
              ),
              if (visible.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyView(
                    title: 'Олдсонгүй',
                    message: 'Шүүлтүүр эсвэл хайлтаа өөрчилнө үү.',
                    action: FilledButton(
                      style: AppButtons.secondary.copyWith(
                        minimumSize: const WidgetStatePropertyAll(
                          Size(180, 48),
                        ),
                      ),
                      onPressed: () => _clearFilters(provider),
                      child: const Text('Шүүлтүүр арилгах'),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver: SliverList.separated(
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => ShipmentCard(
                      shipment: visible[i],
                      showOwner: true,
                      onTap: () =>
                          context.push(Routes.adminShipment(visible[i].id)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «📅 12-р сар 15–21»: бүртгэгдсэн огноогоор шүүнэ. Сонгосон үед «×» гарна.
class _DateRangeButton extends StatelessWidget {
  const _DateRangeButton();

  Future<void> _pick(BuildContext context) async {
    final provider = context.read<AdminShipmentsProvider>();
    final f = provider.filter;
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: f.from != null && f.to != null
          ? DateTimeRange(start: f.from!, end: f.to!)
          : null,
      helpText: 'Бүртгэсэн хугацаа',
      saveText: 'Сонгох',
      cancelText: 'Болих',
    );
    if (range != null) provider.setDateRange(range.start, range.end);
  }

  @override
  Widget build(BuildContext context) {
    final filter = context.select((AdminShipmentsProvider p) => p.filter);
    final from = filter.from;
    final to = filter.to;
    final label = from != null && to != null
        ? Formatters.dateRange(from, to)
        : 'Бүх хугацаа';

    return Material(
      color: filter.hasDateRange ? AppColors.text : AppColors.card,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => _pick(context),
        child: Padding(
          padding: EdgeInsets.fromLTRB(14, 9, filter.hasDateRange ? 6 : 14, 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.calendar_today_rounded,
                size: 15,
                color: filter.hasDateRange ? Colors.white : AppColors.text,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppText.label.copyWith(
                  color: filter.hasDateRange ? Colors.white : AppColors.text,
                ),
              ),
              if (filter.hasDateRange)
                InkResponse(
                  radius: 14,
                  onTap: () => context
                      .read<AdminShipmentsProvider>()
                      .setDateRange(null, null),
                  child: const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Colors.white,
                      semanticLabel: 'Хугацаа арилгах',
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «Төлөвийн тойм»: ачаа бүр төлвийнхөө өнгөөр нэг бөмбөлөг.
class _StatusOverview extends StatelessWidget {
  const _StatusOverview({required this.shipments});

  final List<Shipment> shipments;

  /// Олон ачаатай үед карт хэт томрохгүй.
  static const _maxDots = 60;

  @override
  Widget build(BuildContext context) {
    final sorted = [...shipments]
      ..sort((a, b) => a.status.index.compareTo(b.status.index));
    final shown = sorted.take(_maxDots).toList();
    final rest = sorted.length - shown.length;

    return AppCard(
      color: AppColors.tile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Төлөвийн тойм', style: AppText.caption),
          const SizedBox(height: 12),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final s in shown)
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
              if (rest > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text('+$rest', style: AppText.label),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
