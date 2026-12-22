import 'package:material_ui/material_ui.dart';

import '../../domain/models/shipment_status.dart';

/// Загварын сан (lib/doc/cargo_sketch.png → «01 / Өнгө»).
abstract final class AppColors {
  /// Дэвсгэр.
  static const background = Color(0xFFF5F5F5);

  /// Хавтан: статистикийн карт, оруулах талбар, хоёрдогч товч.
  static const tile = Color(0xFFECECEC);

  /// Жагсаалтын карт, доод цэс.
  static const card = Color(0xFFFFFFFF);

  /// Үндсэн бичвэр, үндсэн товч.
  static const text = Color(0xFF111111);

  /// Дэд бичвэр.
  static const subtext = Color(0xFF8A8A8A);

  static const error = Color(0xFFF03A2E);
  static const errorFill = Color(0xFFFCEBE8);

  // Төлвийн өнгө.
  static const registered = Color(0xFFF6B79A);
  static const atWarehouse = Color(0xFF8EC1E8);
  static const inTransit = Color(0xFF3F6FE0);
  static const arrivedUb = Color(0xFF6FD98A);
  static const delivered = Color(0xFF2A1F1F);

  static Color status(ShipmentStatus s) => switch (s) {
    ShipmentStatus.registered => registered,
    ShipmentStatus.atWarehouse => atWarehouse,
    ShipmentStatus.inTransit => inTransit,
    ShipmentStatus.arrivedUb => arrivedUb,
    ShipmentStatus.delivered => delivered,
  };
}

/// Загварын сан → «02 / Бичвэр».
abstract final class AppText {
  static const display = 'Montserrat';
  static const body = 'Manrope';

  /// «МИНИЙ АЧАА», «НЭВТРЭХ» гэх мэт дэлгэцийн том гарчиг (Montserrat Black).
  static const screenTitle = TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.w900,
    fontSize: 30,
    height: 1.1,
    letterSpacing: -0.5,
    color: AppColors.text,
  );

  /// «SILK ROAD» лого (Montserrat Black 40).
  static const logo = TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.w900,
    fontSize: 40,
    height: 1,
    letterSpacing: -1,
    color: AppColors.text,
  );

  /// Трак код зэрэг Montserrat-аар бичигдэх гарчиг.
  static const codeTitle = TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.w900,
    fontSize: 24,
    letterSpacing: -0.5,
    color: AppColors.text,
  );

  /// «Хүргэлтийн явц» гэх мэт хэсгийн гарчиг (Manrope ExtraBold).
  static const section = TextStyle(
    fontFamily: body,
    fontWeight: FontWeight.w800,
    fontSize: 20,
    color: AppColors.text,
  );

  /// Статистикийн том тоо.
  static const stat = TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.w900,
    fontSize: 26,
    height: 1.1,
    color: AppColors.text,
  );

  static const subtitle = TextStyle(
    fontFamily: body,
    fontSize: 13,
    color: AppColors.subtext,
  );

  /// Талбарын шошго, жижиг тайлбар (Manrope SemiBold 13).
  static const label = TextStyle(
    fontFamily: body,
    fontWeight: FontWeight.w600,
    fontSize: 13,
    color: AppColors.text,
  );

  static const caption = TextStyle(
    fontFamily: body,
    fontWeight: FontWeight.w500,
    fontSize: 11,
    color: AppColors.subtext,
  );
}

/// Бөөрөнхий хүрээтэй боловч шошго нь хүрээн дээр биш, талбарын дотор
/// (filled маягаар) дээш гарна. Загварын «Утасны дугаар / 5511223» шиг.
class FieldBorder extends OutlineInputBorder {
  const FieldBorder({super.borderSide = BorderSide.none})
    : super(borderRadius: AppRadius.field);

  /// `false` үед InputDecorator хүрээнд шошгоны зай гаргахгүй.
  @override
  bool get isOutline => false;

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) => super.paint(canvas, rect, textDirection: textDirection);

  @override
  FieldBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) => FieldBorder(borderSide: borderSide ?? this.borderSide);

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is FieldBorder
      ? FieldBorder(borderSide: BorderSide.lerp(a.borderSide, borderSide, t))
      : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is FieldBorder
      ? FieldBorder(borderSide: BorderSide.lerp(borderSide, b.borderSide, t))
      : super.lerpTo(b, t);
}

abstract final class AppRadius {
  static const field = BorderRadius.all(Radius.circular(16));
  static const card = BorderRadius.all(Radius.circular(20));
}

/// Хоёрдогч (саарал) ба аюултай (улаан хүрээтэй) товчны загвар.
/// Үндсэн хар товч нь [FilledButton]-ийн theme-ээс ирнэ.
abstract final class AppButtons {
  static final secondary = FilledButton.styleFrom(
    backgroundColor: AppColors.tile,
    foregroundColor: AppColors.text,
  );

  static final danger = OutlinedButton.styleFrom(
    foregroundColor: AppColors.error,
    side: const BorderSide(color: AppColors.error, width: 1.5),
  );
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.inTransit,
    primary: AppColors.text,
    onPrimary: Colors.white,
    secondary: AppColors.inTransit,
    surface: AppColors.background,
    onSurface: AppColors.text,
    error: AppColors.error,
  );

  const buttonText = TextStyle(
    fontFamily: AppText.body,
    fontWeight: FontWeight.w700,
    fontSize: 15,
  );
  const buttonSize = Size.fromHeight(54);

  final base = ThemeData(colorScheme: scheme, fontFamily: AppText.body);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    textTheme: base.textTheme.apply(
      fontFamily: AppText.body,
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      // Алдаатай үед цайвар улаан дэвсгэр.
      fillColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.error)
            ? AppColors.errorFill
            : AppColors.tile,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      hintStyle: const TextStyle(color: AppColors.subtext, fontSize: 14),
      labelStyle: const TextStyle(color: AppColors.subtext, fontSize: 14),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.error)
              ? AppColors.error
              : AppColors.subtext,
        ),
      ),
      errorStyle: const TextStyle(
        color: AppColors.error,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      suffixIconColor: AppColors.subtext,
      border: const FieldBorder(),
      enabledBorder: const FieldBorder(),
      focusedBorder: const FieldBorder(
        borderSide: BorderSide(color: AppColors.text, width: 1.5),
      ),
      errorBorder: const FieldBorder(
        borderSide: BorderSide(color: AppColors.error, width: 1.5),
      ),
      focusedErrorBorder: const FieldBorder(
        borderSide: BorderSide(color: AppColors.error, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.text,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.text.withValues(alpha: 0.4),
        disabledForegroundColor: Colors.white,
        minimumSize: buttonSize,
        shape: const StadiumBorder(),
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        minimumSize: buttonSize,
        shape: const StadiumBorder(),
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.text,
        textStyle: buttonText,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
      shape: StadiumBorder(),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.text,
    ),
  );
}
