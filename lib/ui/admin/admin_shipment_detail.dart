import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../data/repositories/shipment_repository.dart';
import '../../domain/models/shipment.dart';
import '../../domain/models/shipment_status.dart';
import '../../domain/pricing.dart';
import '../../domain/shipment_rules.dart';
import '../../router/app_router.dart';
import '../../state/admin_shipments_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/shipment_detail_provider.dart';
import '../common/app_widgets.dart';
import '../common/error_view.dart';
import '../common/form_widgets.dart';
import '../common/loading_view.dart';
import '../common/status_chip.dart';
import '../shipment/status_timeline.dart';
import '../theme/app_theme.dart';

/// Загвар: «08 · Админ — дэлгэрэнгүй». Эзэмшигч, жин ба үнэ, дараагийн төлөв.
class AdminShipmentDetailScreen extends StatelessWidget {
  const AdminShipmentDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().user;
    // Гарах үед router login руу шилжихээс өмнө нэг удаа зурагдаж магадгүй.
    if (user == null) return const SizedBox.shrink();

    // Төлвийн түүхийг ачаалахад хэрэглэгчийн дэлгэрэнгүйн provider-ийг
    // дахин ашиглана (Permissions.canView админд бүгдийг зөвшөөрнө).
    return ChangeNotifierProvider(
      create: (ctx) => ShipmentDetailProvider(
        ctx.read<ShipmentRepository>(),
        user: user,
        id: id,
      )..load(),
      child: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.admin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<ShipmentDetailProvider>();
    // Жин, төлөв солигдмогц жагсаалт дахь шинэ утгыг шууд харуулна.
    final shipment =
        context.watch<AdminShipmentsProvider>().byId(detail.id) ??
        detail.shipment;

    final Widget content;
    if (shipment == null) {
      content = detail.loading
          ? const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: LoadingView(rows: 3),
            )
          : ErrorView(
              message: detail.error ?? 'Ачаа олдсонгүй.',
              onRetry: detail.load,
            );
    } else {
      content = _Content(shipment: shipment, detail: detail);
    }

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
      bottomNavigationBar: shipment == null
          ? null
          : _NextStatusBar(shipment: shipment),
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
    return RefreshIndicator(
      color: AppColors.text,
      // Түүх (detail) ба ачаа өөрөө (жагсаалт) хоёулаа серверээс шинэчлэгдэнэ:
      // дэлгэц ачааг жагсаалтаас уншдаг тул зөвхөн түүхийг шинэчилбэл
      // өөр утаснаас солигдсон төлөв харагдахгүй.
      onRefresh: () => Future.wait([
        detail.load(),
        context.read<AdminShipmentsProvider>().refresh(),
      ]),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          ScreenHeading(
            title: s.trackingCode,
            subtitle: s.description,
            style: AppText.codeTitle,
            singleLine: true,
          ),
          const SizedBox(height: 20),
          _OwnerCard(shipment: s),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusChip(status: s.status, background: AppColors.tile),
          ),
          const SectionTitle('Жин ба үнэ'),
          // Ачаа солигдвол (id өөр) талбарыг шинээр үүсгэнэ.
          _WeightCard(key: ValueKey(s.id), shipment: s),
          const SectionTitle('Хүргэлтийн явц'),
          StatusTimeline(current: s.status, history: detail.history),
        ],
      ),
    );
  }
}

class _OwnerCard extends StatelessWidget {
  const _OwnerCard({required this.shipment});

  final Shipment shipment;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.tile,
              shape: BoxShape.circle,
            ),
            child: const Text('🧑', style: TextStyle(fontSize: 26)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shipment.ownerName ?? '—',
                  style: AppText.section.copyWith(fontSize: 17),
                ),
                if (shipment.ownerPhone != null) ...[
                  const SizedBox(height: 2),
                  Text(shipment.ownerPhone!, style: AppText.subtitle),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Жин оруулах талбар, үнийн шууд тооцоо, «Жин хадгалах».
///
/// Зөвхөн «Агуулахад ирсэн» төлөвт засагдана. Бусад төлөвт яагаад
/// засагдахгүйг тайлбарлана.
class _WeightCard extends StatefulWidget {
  const _WeightCard({super.key, required this.shipment});

  final Shipment shipment;

  @override
  State<_WeightCard> createState() => _WeightCardState();
}

class _WeightCardState extends State<_WeightCard> {
  final _formKey = GlobalKey<FormState>();
  late final _weight = TextEditingController(text: _initialText);
  bool _saving = false;
  String? _error;

  Shipment get _s => widget.shipment;

  bool get _editable => _s.status == ShipmentStatus.atWarehouse;

  String get _initialText =>
      _s.weightKg == null ? '' : Formatters.weightValue(_s.weightKg!);

  /// «2,5» ба «2.5» адил.
  static double? _parse(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  @override
  void didUpdateWidget(_WeightCard old) {
    super.didUpdateWidget(old);
    // Төлөв өөрчлөгдөж засах боломжгүй болсон бол хадгалсан утгыг харуулна.
    if (!_editable && old.shipment.weightKg != _s.weightKg) {
      _weight.text = _initialText;
    }
  }

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<AdminShipmentsProvider>().setWeight(
        _s.id,
        _parse(_weight.text)!,
      );
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Жин хадгалагдлаа')));
    } on AppException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Хадгалж чадсангүй. Дахин оролдоно уу.';
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final note = switch (_s.status) {
      ShipmentStatus.registered => 'Ачаа агуулахад ирсний дараа жинлэнэ.',
      ShipmentStatus.atWarehouse =>
        'Тариф ${Formatters.money(Pricing.tariffPerKg)}/кг, '
            'доод үнэ ${Formatters.money(Pricing.minPrice)}.',
      _ => 'Жинг зөвхөн «Агуулахад ирсэн» төлөвт өөрчилнө.',
    };

    return AppCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _weight,
              enabled: _editable && !_saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              // 4 орон хүртэл бүхэл, 2 орон хүртэл бутархай: «1000», «2.55».
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'^\d{0,4}([.,]\d{0,2})?'),
                ),
              ],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _save(),
              validator: Validators.weight,
              decoration: InputDecoration(
                labelText: 'Жин (кг)',
                hintText: _editable ? '2.5' : 'Жинлээгүй',
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Text('Үнэ:', style: AppText.subtitle),
                const Spacer(),
                // Бичих бүрт үнийг дахин тооцно (хадгалахаас өмнө харагдана).
                ValueListenableBuilder(
                  valueListenable: _weight,
                  builder: (_, value, _) {
                    final price = _previewPrice(value.text);
                    return Text(
                      price == null ? 'Жинлээгүй' : Formatters.money(price),
                      key: const Key('weight-price'),
                      style: price == null
                          ? AppText.label.copyWith(color: AppColors.subtext)
                          : AppText.stat.copyWith(fontSize: 24),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(note, style: AppText.caption),
            if (_error != null) ErrorBanner(_error!),
            if (_editable) ...[
              const SizedBox(height: 14),
              FilledButton(
                style: AppButtons.secondary,
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.text,
                        ),
                      )
                    : Text(_s.isWeighed ? 'Жин шинэчлэх' : 'Жин хадгалах'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Засах үед бичсэн жингээс, бусад үед хадгалсан үнийг.
  int? _previewPrice(String text) {
    if (!_editable) return _s.priceMnt;
    if (Validators.weight(text) != null) return _s.priceMnt;
    return Pricing.priceFor(_parse(text)!);
  }
}

/// «Дараагийн төлөв: Тээвэрлэж байна →». Буцаах боломжгүй тул баталгаажуулна.
///
/// Дүрэм зөрчвөл (жишээ нь жинлээгүй ачааг тээвэрлэх) [ShipmentRules]-ийн
/// алдааг улаан хүрээтэй харуулна: дүрэм UI-д давхар бичигдэхгүй.
class _NextStatusBar extends StatefulWidget {
  const _NextStatusBar({required this.shipment});

  final Shipment shipment;

  @override
  State<_NextStatusBar> createState() => _NextStatusBarState();
}

class _NextStatusBarState extends State<_NextStatusBar> {
  bool _busy = false;
  String? _error;

  @override
  void didUpdateWidget(_NextStatusBar old) {
    super.didUpdateWidget(old);
    // Жин хадгалагдах, төлөв солигдоход хуучин алдаа хамаагүй болно.
    if (old.shipment.status != widget.shipment.status ||
        old.shipment.weightKg != widget.shipment.weightKg) {
      _error = null;
    }
  }

  Future<void> _advance(ShipmentStatus next) async {
    final s = widget.shipment;
    // Баталгаажуулах цонхноос өмнө дүрмийг шалгана.
    try {
      ShipmentRules.ensureTransition(s, next);
    } on RuleViolation catch (e) {
      setState(() => _error = e.message);
      return;
    }
    setState(() => _error = null);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Төлөв солих уу?', style: AppText.section),
        content: Text(
          '${s.trackingCode}: «${s.status.label}» → «${next.label}».\n'
          'Өмнөх төлөв рүү буцаах боломжгүй.',
          style: AppText.subtitle,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Болих'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Шилжүүлэх'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final detail = context.read<ShipmentDetailProvider>();
    String? error;
    try {
      await context.read<AdminShipmentsProvider>().changeStatus(s.id, next);
      // Түүхэнд шинэ мөр нэмэгдсэн.
      detail.load();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('«${next.label}» боллоо')));
    } on AppException catch (e) {
      // Repository / сервер дээрх дүрэм, эрхийн алдаа.
      error = e.message;
    } catch (_) {
      error = 'Төлөв сольж чадсангүй. Дахин оролдоно уу.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final next = widget.shipment.status.next;

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            ErrorBanner(_error!),
            const SizedBox(height: 10),
          ],
          if (next != null)
            FilledButton(
              onPressed: _busy ? null : () => _advance(next),
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  // Нарийн дэлгэцэд хоёр мөр болохгүй, багасна.
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Дараагийн төлөв: ${next.label} →'),
                    ),
            ),
          const SizedBox(height: 8),
          Text(
            next == null
                ? 'Ачаа олгогдсон. Хүргэлт дууссан.'
                : 'Дараагийн шатанд шилжүүлэх',
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
