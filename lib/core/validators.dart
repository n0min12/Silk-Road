/// Формын validator-ууд. `null` буцаавал зөв, эс бөгөөс алдааны мессеж.
abstract final class Validators {
  static final _phone = RegExp(r'^[6-9]\d{7}$');
  static final _trackingCode = RegExp(r'^[A-Za-z0-9]{8,20}$');

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Нэрээ оруулна уу';
    if (v.length < 2) return 'Нэр хамгийн багадаа 2 үсэг';
    return null;
  }

  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Утасны дугаараа оруулна уу';
    if (!_phone.hasMatch(v)) return 'Утас 8 оронтой, 6–9-өөр эхэлнэ';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Нууц үгээ оруулна уу';
    if (v.length < 6) return 'Нууц үг хамгийн багадаа 6 тэмдэгт';
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if ((value ?? '').isEmpty) return 'Нууц үгээ давтан оруулна уу';
    if (value != password) return 'Нууц үг таарахгүй байна';
    return null;
  }

  static String? trackingCode(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Трак кодоо оруулна уу';
    if (!_trackingCode.hasMatch(v)) return '8–20 латин үсэг, тоо';
    return null;
  }

  static const descriptionMaxLength = 200;

  static String? description(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Барааны тайлбараа оруулна уу';
    if (v.length > descriptionMaxLength) {
      return 'Тайлбар $descriptionMaxLength тэмдэгтээс ихгүй';
    }
    return null;
  }

  static String? weight(String? value) {
    final v = value?.trim().replaceAll(',', '.') ?? '';
    if (v.isEmpty) return 'Жингээ оруулна уу';
    final kg = double.tryParse(v);
    if (kg == null) return 'Тоо оруулна уу';
    if (kg <= 0 || kg > 1000) return 'Жин 0-ээс их, 1000 кг хүртэл';
    return null;
  }
}
