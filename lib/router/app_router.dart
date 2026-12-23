import 'package:go_router/go_router.dart';

import '../state/auth_provider.dart';
import '../ui/admin/admin_home.dart';
import '../ui/admin/admin_shipment_detail.dart';
import '../ui/auth/login.dart';
import '../ui/auth/register.dart';
import '../ui/auth/splash.dart';
import '../ui/user/shipment_form.dart';
import '../ui/user/user_home.dart';
import '../ui/shipment/shipment_detail.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const user = '/user';
  static const admin = '/admin';

  // Хэрэглэгчийн ачаа: /user-ийн дэд замууд тул «буцах» нүүр рүү очно.
  static const newShipment = '/user/new';
  static String shipment(int id) => '/user/shipments/$id';
  static String editShipment(int id) => '/user/shipments/$id/edit';

  // Админ: «08 · Админ — дэлгэрэнгүй» (жин, үнэ, төлөв).
  static String adminShipment(int id) => '/admin/shipments/$id';
}

GoRouter createRouter(AuthProvider auth) => GoRouter(
  initialLocation: Routes.splash,
  // AuthProvider notifyListeners() хийх бүрт redirect дахин ажиллана:
  // нэвтэрмэгц нүүр рүү, гармагц login руу автоматаар шилжинэ.
  refreshListenable: auth,
  redirect: (context, state) => authRedirect(
    location: state.matchedLocation,
    initialized: auth.initialized,
    loggedIn: auth.isLoggedIn,
    isAdmin: auth.isAdmin,
  ),
  routes: [
    GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
    GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
    GoRoute(path: Routes.register, builder: (_, _) => const RegisterScreen()),
    GoRoute(
      path: Routes.user,
      builder: (_, _) => const UserHomeScreen(),
      routes: [
        GoRoute(path: 'new', builder: (_, _) => const ShipmentFormScreen()),
        GoRoute(
          path: 'shipments/:id',
          builder: (_, state) =>
              ShipmentDetailScreen(id: _id(state.pathParameters['id'])),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, state) =>
                  ShipmentFormScreen(editId: _id(state.pathParameters['id'])),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: Routes.admin,
      builder: (_, _) => const AdminHomeScreen(),
      routes: [
        GoRoute(
          path: 'shipments/:id',
          builder: (_, state) =>
              AdminShipmentDetailScreen(id: _id(state.pathParameters['id'])),
        ),
      ],
    ),
  ],
);

/// Буруу id (`/user/shipments/abc`) → -1: дэлгэц «олдсонгүй» гэж харуулна.
int _id(String? raw) => int.tryParse(raw ?? '') ?? -1;

/// Router-ийн хамгаалалт. Цэвэр функц тул unit тестээр шалгаж болно.
/// `null` = хүссэн зам руугаа явна, бусад үед буцаах зам.
String? authRedirect({
  required String location,
  required bool initialized,
  required bool loggedIn,
  required bool isAdmin,
}) {
  // 1. Session сэргээгдэж дуустал splash дээр хүлээнэ.
  if (!initialized) return location == Routes.splash ? null : Routes.splash;

  final onAuthPage = location == Routes.login || location == Routes.register;

  // 2. Нэвтрээгүй бол зөвхөн login, register руу орно.
  if (!loggedIn) return onAuthPage ? null : Routes.login;

  // 3. Нэвтэрсэн бол роль бүр зөвхөн өөрийн хэсэгт.
  final home = isAdmin ? Routes.admin : Routes.user;
  final otherRole = isAdmin ? Routes.user : Routes.admin;
  if (onAuthPage || location == Routes.splash) return home;
  if (location == otherRole || location.startsWith('$otherRole/')) return home;
  return null;
}
