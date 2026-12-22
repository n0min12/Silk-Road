import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/config.dart';
import '../../core/errors.dart';
import '../../domain/models/app_user.dart';
import 'auth_repository.dart';

/// Нэвтрэлтийг Firebase Auth хийнэ, ролийг Firestore-ын `users/{uid}`
/// баримтаас уншина (Security Rules үүнийг хамгаална). Амжилттай бүрт
/// SQLite дахь хуулбарыг шинэчилнэ: интернетгүй үед түүгээр нэвтэрнэ.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._local, this._auth, this._firestore);

  final SqliteAuthRepository _local;
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static String _phoneToEmail(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return '$digits@silkroad.local';
  }

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  @override
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    final UserCredential cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(
        email: _phoneToEmail(phone),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapError(e);
    }
    final firebaseUser = cred.user!;

    try {
      // Rules: хэрэглэгч зөвхөн role: 'user'-тэй баримт үүсгэж чадна.
      await _userDoc(firebaseUser.uid).set({
        'name': name.trim(),
        'phone': phone.trim(),
        'role': UserRole.user.dbValue,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Баримт бичигдээгүй бол Auth бүртгэлийг буцааж устгана: дахин
      // бүртгүүлэхэд «утас бүртгэлтэй» гэж гацахгүй.
      await firebaseUser.delete();
      throw const AuthException('Бүртгэл үүсгэж чадсангүй. Дахин оролдоно уу.');
    }

    return _local.upsertUser(
      name: name,
      phone: phone,
      password: password,
      role: UserRole.user,
      firebaseUid: firebaseUser.uid,
    );
  }

  @override
  Future<AppUser> login({
    required String phone,
    required String password,
  }) async {
    final UserCredential cred;
    try {
      cred = await _auth.signInWithEmailAndPassword(
        email: _phoneToEmail(phone),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      // Интернетгүй үед төхөөрөмж дээрх hash-аар нэвтэрнэ.
      if (e.code == 'network-request-failed') {
        return _local.login(phone: phone, password: password);
      }
      throw _mapError(e);
    }
    final uid = cred.user!.uid;

    final doc = await _userDoc(uid).get();
    final String name;
    final UserRole role;
    if (doc.exists) {
      final data = doc.data()!;
      name = data['name'] as String;
      role = UserRole.fromDb(data['role'] as String);
    } else {
      // Баримт байхгүй: туршилтын админы анхны нэвтрэлт (Rules зөвхөн
      // админы и-мэйлд role: 'admin' зөвшөөрнө), эсвэл бүртгэл дутуу үлдсэн.
      final isAdmin = phone.trim() == AppConfig.adminPhone;
      role = isAdmin ? UserRole.admin : UserRole.user;
      name = isAdmin
          ? AppConfig.adminName
          : (await _local.findByPhone(phone))?.name ?? phone.trim();
      await _userDoc(uid).set({
        'name': name,
        'phone': phone.trim(),
        'role': role.dbValue,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    return _local.upsertUser(
      name: name,
      phone: phone,
      password: password,
      role: role,
      firebaseUid: uid,
    );
  }

  @override
  Future<AppUser?> findById(int id) => _local.findById(id);

  @override
  Future<void> logout() => _auth.signOut();

  static AuthException _mapError(FirebaseAuthException e) => switch (e.code) {
    'email-already-in-use' => const AuthException(
      'Энэ утасны дугаар бүртгэлтэй байна.',
    ),
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' ||
    'invalid-email' => const AuthException('Утас эсвэл нууц үг буруу байна.'),
    'too-many-requests' => const AuthException(
      'Олон удаа буруу оролдлоо. Түр хүлээгээд дахин оролдоно уу.',
    ),
    'network-request-failed' => const AuthException(
      'Интернет холболтоо шалгана уу.',
    ),
    _ => AuthException('Алдаа гарлаа (${e.code}).'),
  };
}
