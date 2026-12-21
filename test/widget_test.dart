import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:silk_road/core/errors.dart';
import 'package:silk_road/data/local/session_storage.dart';
import 'package:silk_road/data/repositories/auth_repository.dart';
import 'package:silk_road/domain/models/app_user.dart';
import 'package:silk_road/state/auth_provider.dart';
import 'package:silk_road/ui/auth/login.dart';

/// Өгөгдлийн сангүй хуурамч repository: нууц үг үргэлж буруу.
class _WrongPasswordRepository implements AuthRepository {
  @override
  Future<AppUser> login({required String phone, required String password}) =>
      Future.error(const AuthException('Утас эсвэл нууц үг буруу байна.'));

  @override
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<AppUser?> findById(int id) async => null;

  @override
  Future<void> logout() async {}
}

Future<void> pumpLogin(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final auth = AuthProvider(_WrongPasswordRepository(), SessionStorage(prefs));
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: auth,
      child: const MaterialApp(home: LoginScreen()),
    ),
  );
}

void main() {
  testWidgets('хоосон форм илгээхэд validator алдаа харуулна', (tester) async {
    await pumpLogin(tester);
    await tester.tap(find.text('Нэвтрэх'));
    await tester.pump();

    expect(find.text('Утасны дугаараа оруулна уу'), findsWidgets);
    expect(find.text('Нууц үгээ оруулна уу'), findsWidgets);
  });

  testWidgets('буруу нууц үгэнд мессеж харуулна', (tester) async {
    await pumpLogin(tester);
    await tester.enterText(find.byType(TextFormField).at(0), '99112233');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
    await tester.tap(find.text('Нэвтрэх'));
    await tester.pumpAndSettle();

    expect(find.text('Утас эсвэл нууц үг буруу байна.'), findsOneWidget);
  });
}
