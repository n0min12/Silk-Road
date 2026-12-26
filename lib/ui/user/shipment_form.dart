import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/errors.dart';
import '../../core/validators.dart';
import '../../domain/models/shipment.dart';
import '../../domain/models/shipment_status.dart';
import '../../router/app_router.dart';
import '../../state/user_shipments_provider.dart';
import '../common/app_widgets.dart';
import '../common/error_view.dart';
import '../common/form_widgets.dart';
import '../common/loading_view.dart';
import '../theme/app_theme.dart';

/// Загвар: «05 · Шинэ ачаа». [editId] өгвөл засах горим: трак код
/// түгжигдэж, зөвхөн тайлбар засагдана (firestore.rules-тэй ижил).
class ShipmentFormScreen extends StatelessWidget {
  const ShipmentFormScreen({super.key, this.editId});

  final int? editId;

  @override
  Widget build(BuildContext context) {
    final id = editId;
    if (id == null) return const _FormBody();

    final provider = context.watch<UserShipmentsProvider>();
    final shipment = provider.byId(id);

    Widget fallback(Widget child) => Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            children: [
              TopBar(
                leading: CircleIconButton.back(
                  onPressed: () => _close(context),
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );

    if (shipment == null) {
      return fallback(
        provider.initialLoading
            ? const LoadingView(rows: 2)
            : const ErrorView(message: 'Ачаа олдсонгүй.'),
      );
    }
    if (shipment.status != ShipmentStatus.registered) {
      return fallback(
        const ErrorView(
          message: 'Зөвхөн «Бүртгүүлсэн» төлөвтэй ачааг засах боломжтой.',
        ),
      );
    }
    return _FormBody(editing: shipment);
  }
}

void _close(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(Routes.user);
  }
}

class _FormBody extends StatefulWidget {
  const _FormBody({this.editing});

  final Shipment? editing;

  @override
  State<_FormBody> createState() => _FormBodyState();
}

class _FormBodyState extends State<_FormBody> {
  final _formKey = GlobalKey<FormState>();
  late final _code = TextEditingController(text: widget.editing?.trackingCode);
  late final _description = TextEditingController(
    text: widget.editing?.description,
  );
  bool _busy = false;
  bool _saved = false;
  bool _dirty = false;
  String? _error;

  bool get _isEdit => widget.editing != null;

  @override
  void initState() {
    super.initState();
    _code.addListener(_updateDirty);
    _description.addListener(_updateDirty);
  }

  @override
  void dispose() {
    _code.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Хадгалаагүй өөрчлөлт байгаа эсэх. Засах үед анхны тайлбартай,
  /// шинэ ачаа нэмэх үед хоосон талбартай харьцуулна.
  void _updateDirty() {
    final original = widget.editing;
    final dirty = original != null
        ? _description.text.trim() != original.description.trim()
        : _code.text.trim().isNotEmpty || _description.text.trim().isNotEmpty;
    if (dirty != _dirty) setState(() => _dirty = dirty);
  }

  /// Буцах товч: өөрчлөлт байвал баталгаажуулалт асууна.
  Future<void> _leave() async {
    if (_dirty && !_saved && !await _confirmDiscard()) return;
    if (mounted) _close(context);
  }

  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(
          _isEdit ? 'Өөрчлөлтийг хадгалахгүй юу?' : 'Ачаа нэмэхээ болих уу?',
          style: AppText.section,
        ),
        content: const Text(
          'Хадгалаагүй өөрчлөлт устах болно.',
          style: AppText.subtitle,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Үргэлжлүүлэх'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Хадгалахгүй гарах'),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });

    final provider = context.read<UserShipmentsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_isEdit) {
        await provider.updateDescription(widget.editing!.id, _description.text);
      } else {
        await provider.create(
          trackingCode: _code.text,
          description: _description.text,
        );
      }
      if (!mounted) return;
      setState(() => _saved = true);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(_isEdit ? 'Хадгалагдлаа' : 'Ачаа нэмэгдлээ')),
        );
      _close(context);
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Хадгалж чадсангүй. Дахин оролдоно уу.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Андройдын буцах товч, iOS-ийн swipe-ийг мөн барьж авна.
    return PopScope(
      canPop: !_dirty || _saved,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              TopBar(leading: CircleIconButton.back(onPressed: _leave)),
              const SizedBox(height: 16),
              ScreenHeading(
                title: _isEdit ? 'Ачаа засах' : 'Шинэ ачаа',
                subtitle: _isEdit
                    ? 'Барааны тайлбараа засна уу'
                    : 'Илгээмжийн мэдээлэл оруулах',
              ),
              const SizedBox(height: 32),
              TextFormField(
                controller: _code,
                enabled: !_isEdit,
                autofocus: !_isEdit,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                maxLength: 20,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                  _UpperCaseFormatter(),
                ],
                validator: _isEdit ? null : Validators.trackingCode,
                style: AppText.label.copyWith(fontSize: 15, letterSpacing: 0.5),
                decoration: InputDecoration(
                  labelText: 'Трак код',
                  helperText: _isEdit
                      ? 'Трак кодыг өөрчлөх боломжгүй'
                      : '8–20 латин үсэг, тоо',
                  helperStyle: AppText.caption,
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                autofocus: _isEdit,
                minLines: 4,
                maxLines: 6,
                maxLength: Validators.descriptionMaxLength,
                textCapitalization: TextCapitalization.sentences,
                validator: Validators.description,
                decoration: const InputDecoration(
                  labelText: 'Барааны тайлбар',
                  hintText: 'Жишээ нь: Гутал, 2 хос',
                  alignLabelWithHint: true,
                  counterText: '',
                ),
              ),
              if (_error != null) ErrorBanner(_error!),
              const SizedBox(height: 24),
              SubmitButton(label: 'Хадгалах', busy: _busy, onPressed: _submit),
              if (!_isEdit) ...[
                const SizedBox(height: 16),
                const Text(
                  'Трак кодоо илгээмжийн баримтаас харна уу.',
                  style: AppText.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
