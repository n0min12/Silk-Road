import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:silk_road/data/local/session_storage.dart';
import 'package:silk_road/data/repositories/auth_repository.dart';
import 'package:silk_road/data/repositories/shipment_repository.dart';
import 'package:silk_road/domain/models/app_user.dart';
import 'package:silk_road/domain/models/shipment_status.dart';
import 'package:silk_road/router/app_router.dart';
import 'package:silk_road/state/admin_shipments_provider.dart';
import 'package:silk_road/state/auth_provider.dart';
import 'package:silk_road/state/user_shipments_provider.dart';
import 'package:silk_road/ui/theme/app_theme.dart';

import 'fakes/memory_shipment_repository.dart';

/// Бүх дэлгэц хамгийн хүнд нөхцөлд (320 pt өргөн, фонт 1.3×, урт нэр,
/// 20 тэмдэгт трак код, 999.99 кг) давхцалгүй (overflow) зурагдах эсэх.
///
/// Тестийн анхдагч фонт бодит фонтоос өөр өргөнтэй тул апп-ын фонтыг
/// (assets/fonts) ачаална.

final _user = AppUser(
  id: 1,
  name: 'Бат-Эрдэнэ',
  phone: '99112233',
  role: UserRole.user,
  createdAt: DateTime(2026),
);
final _admin = AppUser(
  id: 100,
  name: 'Админ',
  phone: '99000000',
  role: UserRole.admin,
  createdAt: DateTime(2026),
);

class _AuthRepo implements AuthRepository {
  _AuthRepo(this.who);

  final AppUser? who;

  @override
  Future<AppUser> login({
    required String phone,
    required String password,
  }) async => who!;
  @override
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) => throw UnimplementedError();
  @override
  Future<AppUser?> findById(int id) async => who;
  @override
  Future<void> logout() async {}
}

Future<void> _loadFonts() async {
  for (final family in ['Montserrat', 'Manrope']) {
    final loader = FontLoader(family);
    for (final f in Directory('assets/fonts').listSync()) {
      if (f.uri.pathSegments.last.startsWith(family)) {
        loader.addFont(
          Future.value(ByteData.sublistView(File(f.path).readAsBytesSync())),
        );
      }
    }
    await loader.load();
  }
}

MemoryShipmentRepository _worstCase() {
  final repo = MemoryShipmentRepository(
    owners: {
      1: ('Бат-Эрдэнэ Ганболдын Тэмүүлэн', '99112233'),
      2: ('Номин', '88114422'),
    },
  );
  repo
    ..seed(
      ownerId: 1,
      code: 'AB2026122012345678XX',
      description:
          'Гутал, 2 хос — Nike Air Max, хар өнгөтэй, 42 размер, '
          'хайрцагтай, бэлэг',
    )
    ..seed(
      ownerId: 1,
      code: 'LP2026120503CN',
      status: ShipmentStatus.inTransit,
      weightKg: 999.99,
    )
    ..seed(ownerId: 2, code: 'CD20261221YY', status: ShipmentStatus.atWarehouse)
    ..seed(
      ownerId: 1,
      code: 'EF20261222ZZ',
      status: ShipmentStatus.delivered,
      weightKg: 12.75,
    );
  return repo;
}

Future<void> _pump(WidgetTester tester, AppUser? who, String location) async {
  SharedPreferences.setMockInitialValues({});
  final auth = AuthProvider(
    _AuthRepo(who),
    SessionStorage(await SharedPreferences.getInstance()),
  );
  if (who != null) await auth.login(phone: who.phone, password: 'x');
  await auth.restoreSession();
  final repo = _worstCase();
  final router = createRouter(auth)..go(location);

  tester.view.physicalSize = const Size(320, 640) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        Provider<ShipmentRepository>.value(value: repo),
        ChangeNotifierProxyProvider<AuthProvider, UserShipmentsProvider>(
          create: (_) => UserShipmentsProvider(repo),
          update: (_, a, p) => p!..setUser(a.user),
        ),
        ChangeNotifierProxyProvider<AuthProvider, AdminShipmentsProvider>(
          create: (_) => AdminShipmentsProvider(repo),
          update: (_, a, p) => p!..setUser(a.user),
        ),
      ],
      child: MaterialApp.router(
        theme: buildAppTheme(),
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  final screens = <String, (AppUser?, String)>{
    'Нэвтрэх': (null, Routes.login),
    'Бүртгүүлэх': (null, Routes.register),
    'Миний ачаа': (_user, Routes.user),
    'Шинэ ачаа': (_user, Routes.newShipment),
    'Ачаа засах': (_user, Routes.editShipment(1)),
    'Дэлгэрэнгүй (Бүртгүүлсэн)': (_user, Routes.shipment(1)),
    'Дэлгэрэнгүй (Тээвэрлэж)': (_user, Routes.shipment(2)),
    'Бүх ачаа': (_admin, Routes.admin),
    'Админ дэлгэрэнгүй (Бүртгүүлсэн)': (_admin, Routes.adminShipment(1)),
    'Админ дэлгэрэнгүй (Агуулахад)': (_admin, Routes.adminShipment(3)),
    'Админ дэлгэрэнгүй (Олгосон)': (_admin, Routes.adminShipment(4)),
  };

  for (final MapEntry(key: name, value: (who, location)) in screens.entries) {
    testWidgets('$name: 320pt, фонт 1.3× давхцалгүй', (tester) async {
      await _pump(tester, who, location);
      // Overflow гарвал FlutterError болж тест өөрөө унана.
      expect(tester.takeException(), isNull);
    });
  }
}
