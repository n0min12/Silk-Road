enum UserRole {
  user('user'),
  admin('admin');

  const UserRole(this.dbValue);

  final String dbValue;

  static UserRole fromDb(String value) => values.firstWhere(
    (r) => r.dbValue == value,
    orElse: () => throw ArgumentError.value(value, 'role', 'Unknown role'),
  );
}

/// `users` хүснэгтийн мөр. Нууц үгийн hash, salt-ыг энд агуулахгүй:
/// тэдгээр нь зөвхөн auth давхаргад хэрэглэгдэнэ.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    required this.createdAt,
    this.firebaseUid,
  });

  final int id;
  final String name;
  final String phone;
  final UserRole role;
  final DateTime createdAt;

  /// Firebase Auth-ийн uid. Зөвхөн төхөөрөмж дээр (offline) нэвтэрсэн бол `null`.
  final String? firebaseUid;

  bool get isAdmin => role == UserRole.admin;

  factory AppUser.fromMap(Map<String, Object?> map) => AppUser(
    id: map['id'] as int,
    name: map['name'] as String,
    phone: map['phone'] as String,
    role: UserRole.fromDb(map['role'] as String),
    createdAt: DateTime.parse(map['created_at'] as String),
    firebaseUid: map['firebase_uid'] as String?,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'phone': phone,
    'role': role.dbValue,
    'created_at': createdAt.toIso8601String(),
    'firebase_uid': firebaseUid,
  };
}
