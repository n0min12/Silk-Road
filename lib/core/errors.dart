/// Хэрэглэгчид шууд харуулж болох мессежтэй алдааны үндсэн класс.
sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Нэвтрэх, бүртгүүлэхэд гарах алдаа (буруу нууц үг, давхар утас г.м.).
class AuthException extends AppException {
  const AuthException(super.message);
}

/// Тухайн ролийн эрхгүй үйлдэл.
class PermissionDenied extends AppException {
  const PermissionDenied([super.message = 'Танд энэ үйлдлийн эрх байхгүй.']);
}

/// Системийн дүрэм зөрчсөн (төлөв алгасах, жингүй ачаа г.м.).
class RuleViolation extends AppException {
  const RuleViolation(super.message);
}
