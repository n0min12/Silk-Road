import 'package:sqflite/sqflite.dart';

import '../../core/errors.dart';
import '../../domain/models/app_user.dart';
import '../local/app_database.dart';
import '../local/password_hasher.dart';

/// Нэвтрэлтийн өгөгдлийн давхарга. UI болон Provider нь зөвхөн энэ
/// интерфэйсийг мэднэ: SQL, hash-ийн талаар юу ч мэдэхгүй.
abstract interface class AuthRepository {
  /// Аппаас бүртгүүлсэн хүн үргэлж [UserRole.user] ролетой.
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  });

  /// Буруу утас, нууц үг бол [AuthException].
  Future<AppUser> login({required String phone, required String password});

  Future<AppUser?> findById(int id);

  Future<void> logout();
}

class SqliteAuthRepository implements AuthRepository {
  SqliteAuthRepository(this._database);

  final AppDatabase _database;

  Database get _db => _database.db;

  static const _publicColumns = [
    'id',
    'name',
    'phone',
    'role',
    'created_at',
    'firebase_uid',
  ];

  @override
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    final salt = PasswordHasher.generateSalt();
    final createdAt = DateTime.now();
    try {
      // `?` параметрүүд: SQL injection-оос хамгаална.
      final id = await _db.insert('users', {
        'name': name.trim(),
        'phone': phone.trim(),
        'password_hash': PasswordHasher.hash(password, salt),
        'salt': salt,
        'role': UserRole.user.dbValue,
        'created_at': createdAt.toIso8601String(),
      });
      return AppUser(
        id: id,
        name: name.trim(),
        phone: phone.trim(),
        role: UserRole.user,
        createdAt: createdAt,
      );
    } on DatabaseException catch (e) {
      // `users.phone` UNIQUE тул давхар утас энд баригдана.
      if (e.isUniqueConstraintError()) {
        throw const AuthException('Энэ утасны дугаар бүртгэлтэй байна.');
      }
      rethrow;
    }
  }

  @override
  Future<AppUser> login({
    required String phone,
    required String password,
  }) async {
    final rows = await _db.query(
      'users',
      where: 'phone = ?',
      whereArgs: [phone.trim()],
      limit: 1,
    );
    // Утас олдоогүй, нууц үг буруу хоёрт ижил мессеж: аль нь буруу болохыг
    // халдагчид мэдэгдэхгүй.
    const error = AuthException('Утас эсвэл нууц үг буруу байна.');
    if (rows.isEmpty) throw error;
    final row = rows.first;
    final ok = PasswordHasher.verify(
      password,
      row['salt'] as String,
      row['password_hash'] as String,
    );
    if (!ok) throw error;
    return AppUser.fromMap(row);
  }

  @override
  Future<AppUser?> findById(int id) async {
    final rows = await _db.query(
      'users',
      columns: _publicColumns,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  @override
  Future<void> logout() async {}

  Future<AppUser?> findByPhone(String phone) async {
    final rows = await _db.query(
      'users',
      columns: _publicColumns,
      where: 'phone = ?',
      whereArgs: [phone.trim()],
      limit: 1,
    );
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  /// Firebase-ээр амжилттай нэвтэрсний дараа төхөөрөмж дээрх хуулбарыг
  /// шинэчилнэ: утсаар нь олоод update, байхгүй бол insert. Нууц үгийн hash
  /// шинэчлэгдэх тул дараа нь интернетгүй үед ч нэвтэрч болно.
  ///
  /// REPLACE ашиглахгүй: мөрийг устгаад дахин нэмбэл id өөрчлөгдөж, CASCADE
  /// хэрэглэгчийн ачааг устгана.
  Future<AppUser> upsertUser({
    required String name,
    required String phone,
    required String password,
    required UserRole role,
    required String firebaseUid,
  }) {
    return _db.transaction((txn) async {
      final salt = PasswordHasher.generateSalt();
      final values = {
        'name': name.trim(),
        'password_hash': PasswordHasher.hash(password, salt),
        'salt': salt,
        'role': role.dbValue,
        'firebase_uid': firebaseUid,
      };
      final existing = await txn.query(
        'users',
        columns: ['id', 'created_at'],
        where: 'phone = ?',
        whereArgs: [phone.trim()],
        limit: 1,
      );
      final int id;
      final DateTime createdAt;
      if (existing.isEmpty) {
        createdAt = DateTime.now();
        id = await txn.insert('users', {
          ...values,
          'phone': phone.trim(),
          'created_at': createdAt.toIso8601String(),
        });
      } else {
        id = existing.first['id'] as int;
        createdAt = DateTime.parse(existing.first['created_at'] as String);
        await txn.update('users', values, where: 'id = ?', whereArgs: [id]);
      }
      return AppUser(
        id: id,
        name: name.trim(),
        phone: phone.trim(),
        role: role,
        createdAt: createdAt,
        firebaseUid: firebaseUid,
      );
    });
  }
}
