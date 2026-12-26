import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../data/repositories/shipment_repository.dart';
import '../../domain/models/shipment.dart';
import '../../domain/models/shipment_status.dart';
import '../../domain/permissions.dart';
import '../../domain/pricing.dart';
import '../../router/app_router.dart';
import '../../state/auth_provider.dart';
import '../../state/shipment_detail_provider.dart';
import '../../state/user_shipments_provider.dart';
import '../common/app_widgets.dart';
import '../common/error_view.dart';
import '../common/loading_view.dart';
import '../common/mascot.dart';
import '../theme/app_theme.dart';
import 'status_timeline.dart';

/// Загвар: «06 · Ачааны дэлгэрэнгүй», «06a · Дэлгэрэнгүй» (Бүртгүүлсэн
/// төлөвт «Засах», «Устгах» товчтой).
class ShipmentDetailScreen extends StatelessWidget {
  const ShipmentDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().user;
    // Гарах үед router login руу шилжихээс өмнө нэг удаа зурагдаж магадгүй.
    if (user == null) return const SizedBox.shrink();

    return ChangeNotifierProvider(
      create: (ctx) => ShipmentDetailProvider(
        ctx.read<ShipmentRepository>(),
        user: user,
        id: id,
      )..load(),
      child: const _DetailBody(),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody();

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.user);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<ShipmentDetailProvider>();
    // Засварын дараа жагсаалт дахь шинэ утгыг шууд харуулна.
    final shipment =
        context.watch<UserShipmentsProvider>().byId(detail.id) ??
        detail.shipment;

    final Widget content;
    if (shipment == null) {
      content = detail.loading
          ? const LoadingView(rows: 3)
          : ErrorView(
              message: detail.error ?? 'Ачаа олдсонгүй.',
              onRetry: detail.load,
            );
    } else {
      content = _Content(shipment: shipment, detail: detail);
    }

    final canModify =
        shipment != null && Permissions.canEdit(detail.user, shipment);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: TopBar(
                leading: CircleIconButton.back(onPressed: () => _back(context)),
              ),
            ),
            Expanded(child: content),
          ],
        ),
      ),
      bottomNavigationBar: canModify ? _Actions(shipment: shipment) : null,
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.shipment, required this.detail});

  final Shipment shipment;
  final ShipmentDetailProvider detail;

  @override
  Widget build(BuildContext context) {
    final s = shipment;
    const valueStyle = TextStyle(
      fontFamily: AppText.body,
      fontWeight: FontWeight.w800,
      fontSize: 15,
      color: AppColors.text,
    );

    return RefreshIndicator(
      color: AppColors.text,
      // Түүх (detail) ба ачаа өөрөө (жагсаалт) хоёулаа серверээс шинэчлэгдэнэ:
      // дэлгэц ачааг жагсаалтаас уншдаг тул зөвхөн түүхийг шинэчилбэл
      // өөр утаснаас солигдсон төлөв харагдахгүй.
      onRefresh: () => Future.wait([
        detail.load(),
        context.read<UserShipmentsProvider>().refresh(),
      ]),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          ScreenHeading(
            title: s.trackingCode,
            subtitle: s.description,
            style: AppText.codeTitle,
            singleLine: true,
          ),
          const SizedBox(height: 12),
          Center(
            child: MascotImage(
              s.status == ShipmentStatus.inTransit ? Mascot.fly : Mascot.wave,
              size: 110,
            ),
          ),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: StatTile(
                    label: 'Жин',
                    value: s.weightKg == null
                        ? '—'
                        : Formatters.weight(s.weightKg!),
                    valueStyle: valueStyle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatTile(
                    label: 'Тариф',
                    value: '${Formatters.money(Pricing.tariffPerKg)}/кг',
                    valueStyle: valueStyle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatTile(
                    label: 'Үнэ',
                    value: s.priceMnt == null
                        ? 'Жинлээгүй'
                        : Formatters.money(s.priceMnt!),
                    valueStyle: valueStyle,
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('Хүргэлтийн явц'),
          StatusTimeline(current: s.status, history: detail.history),
        ],
      ),
    );
  }
}

/// «Засах» (саарал), «Устгах» (улаан хүрээтэй).
class _Actions extends StatelessWidget {
  const _Actions({required this.shipment});

  final Shipment shipment;

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Ачааг устгах уу?', style: AppText.section),
        content: Text(
          '${shipment.trackingCode} ачаа болон түүний түүх бүр мөсөн устгагдана.',
          style: AppText.subtitle,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Болих'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<UserShipmentsProvider>().delete(shipment.id);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Ачаа устгагдлаа')));
      if (context.mounted) context.go(Routes.user);
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Устгаж чадсангүй. Дахин оролдоно уу.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: FilledButton(
              style: AppButtons.secondary,
              onPressed: () => context.push(Routes.editShipment(shipment.id)),
              child: const Text('Засах'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton(
              style: AppButtons.danger,
              onPressed: () => _delete(context),
              child: const Text('Устгах'),
            ),
          ),
        ],
      ),
    );
  }
}
