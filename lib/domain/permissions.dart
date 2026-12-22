import 'models/app_user.dart';
import 'models/shipment.dart';
import 'models/shipment_status.dart';

/// Хэн юу хийж болох. UI товч харуулах эсэхээ, repository үйлдлээ
/// зөвшөөрөх эсэхээ эндээс шийднэ (firestore.rules-тэй ижил дүрэм).
abstract final class Permissions {
  /// Админ бүгдийг, хэрэглэгч зөвхөн өөрийнхийг харна.
  static bool canView(AppUser user, Shipment s) =>
      user.isAdmin || s.ownerId == user.id;

  /// Ачаа зөвхөн хэрэглэгч нэмнэ (админ биш).
  static bool canCreate(AppUser user) => !user.isAdmin;

  /// Эзэмшигч зөвхөн «Бүртгүүлсэн» төлөвт тайлбараа засна.
  static bool canEdit(AppUser user, Shipment s) =>
      !user.isAdmin &&
      s.ownerId == user.id &&
      s.status == ShipmentStatus.registered;

  /// Устгах нь засахтай ижил нөхцөлтэй. Админ устгахгүй.
  static bool canDelete(AppUser user, Shipment s) => canEdit(user, s);

  /// Төлөв солих, жинлэх нь зөвхөн админд.
  static bool canManage(AppUser user) => user.isAdmin;
}
