import 'package:flutter_test/flutter_test.dart';
import 'package:silk_road/router/app_router.dart';

String? redirect(
  String location, {
  bool initialized = true,
  bool loggedIn = false,
  bool isAdmin = false,
}) => authRedirect(
  location: location,
  initialized: initialized,
  loggedIn: loggedIn,
  isAdmin: isAdmin,
);

void main() {
  test('session сэргээгдэх хүртэл splash дээр байна', () {
    expect(redirect(Routes.user, initialized: false), Routes.splash);
    expect(redirect(Routes.splash, initialized: false), isNull);
  });

  test('нэвтрээгүй бол login руу буцаана', () {
    expect(redirect(Routes.user), Routes.login);
    expect(redirect(Routes.admin), Routes.login);
    expect(redirect(Routes.register), isNull);
  });

  test('хэрэглэгч админы зам руу шууд очиход буцаана', () {
    expect(redirect(Routes.admin, loggedIn: true), Routes.user);
    expect(redirect('${Routes.admin}/x', loggedIn: true), Routes.user);
    expect(redirect(Routes.user, loggedIn: true), isNull);
  });

  test('админ хэрэглэгчийн зам руу очиход буцаана', () {
    expect(redirect(Routes.user, loggedIn: true, isAdmin: true), Routes.admin);
    expect(redirect(Routes.admin, loggedIn: true, isAdmin: true), isNull);
  });

  test('нэвтэрсэн хүн login руу очвол нүүр рүүгээ', () {
    expect(redirect(Routes.login, loggedIn: true), Routes.user);
    expect(redirect(Routes.login, loggedIn: true, isAdmin: true), Routes.admin);
  });
}
