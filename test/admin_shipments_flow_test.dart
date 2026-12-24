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
import 'package:silk_road/ui/theme/app_theme.dart';

import 'fakes/memory_shipment_repository.dart';

final _admin = AppUser(
  id: 100,
  name: 'Админ',
  phone: '99000000',
  role: UserRole.admin,
  createdAt: DateTime(2026),
);

class _AuthRepo implements AuthRepository {
  @override
  Future<AppUser> login({
    required String phone,
    required String password,
  }) async => _admin;
  @override
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) => throw UnimplementedError();
  @override
  Future<AppUser?> findById(int id) async => id == _admin.id ? _admin : null;
  @override
  Future<void> logout() async {}
}

/// Бат-Эрдэнэ: 2 ачаа, Номин: 2 ачаа, янз бүрийн төлөвтэй.
MemoryShipmentRepository _seeded() {
  final repo = MemoryShipmentRepository(
    owners: {1: ('Бат-Эрдэнэ', '99112233'), 2: ('Номин', '88114422')},
  );
  repo
    ..seed(
      ownerId: 1,
      code: 'YT2026120501CN',
      description: 'Гутал, 2 хос',
      createdAt: DateTime(2026, 12, 15),
    )
    ..seed(
      ownerId: 2,
      code: 'LP2026120503CN',
      status: ShipmentStatus.inTransit,
      weightKg: 1.2,
      createdAt: DateTime(2026, 12, 16),
    )
    ..seed(
      ownerId: 1,
      code: 'AB20261220XX',
      status: ShipmentStatus.delivered,
      weightKg: 4,
      createdAt: DateTime(2026, 12, 17),
    )
    ..seed(ownerId: 2, code: 'CD20261221YY', createdAt: DateTime(2026, 12, 18));
  return repo;
}

Future<void> _pumpApp(
  WidgetTester tester,
  MemoryShipmentRepository repo,
) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final auth = AuthProvider(_AuthRepo(), SessionStorage(prefs));
  await auth.login(phone: _admin.phone, password: 'x');
  await auth.restoreSession();
  final router = createRouter(auth)..go(Routes.admin);

  // Жагсаалт урт тул өндөр дэлгэц.
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 2.7;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        Provider<ShipmentRepository>.value(value: repo),
        ChangeNotifierProxyProvider<AuthProvider, AdminShipmentsProvider>(
          create: (_) => AdminShipmentsProvider(repo),
          update: (_, auth, p) => p!..setUser(auth.user),
        ),
      ],
      child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('жагсаалт: тоо, төлвөөр шүүх, хайх', (tester) async {
    await _pumpApp(tester, _seeded());

    expect(find.text('БҮХ АЧАА'), findsOneWidget);
    expect(find.text('4 ачаа'), findsOneWidget);
    expect(find.text('Бүртгүүлсэн 2'), findsOneWidget);
    expect(find.text('Тээвэрлэж 1'), findsOneWidget);
    expect(find.text('Олгосон 1'), findsOneWidget);
    // Жинлэсэн ачааны карт: «1.2 кг · 3,600₮».
    expect(find.text('1.2 кг · 3,600₮'), findsOneWidget);

    // Төлвөөр шүүх → дахин дарвал арилна.
    await tester.tap(find.text('Бүртгүүлсэн 2'));
    await tester.pumpAndSettle();
    expect(find.text('YT2026120501CN'), findsOneWidget);
    expect(find.text('CD20261221YY'), findsOneWidget);
    expect(find.text('LP2026120503CN'), findsNothing);
    expect(find.text('2 / 4'), findsOneWidget);

    // Хайлт шүүлттэй хамт: Номины утас.
    await tester.enterText(find.byType(TextField), '8811');
    await tester.pumpAndSettle();
    expect(find.text('CD20261221YY'), findsOneWidget);
    expect(find.text('YT2026120501CN'), findsNothing);
    // Чипийн тоо хайлтыг дагана: Номин 1 бүртгүүлсэн, 1 тээвэрлэж буй.
    expect(find.text('Бүртгүүлсэн 1'), findsOneWidget);
    expect(find.text('Тээвэрлэж 1'), findsOneWidget);

    // Трак кодоор (жижиг үсгээр ч) хайх.
    await tester.enterText(find.byType(TextField), 'cd2026');
    await tester.pumpAndSettle();
    expect(find.text('CD20261221YY'), findsOneWidget);
    expect(find.text('YT2026120501CN'), findsNothing);

    // Олдохгүй хайлт → «Шүүлтүүр арилгах».
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('Олдсонгүй'), findsOneWidget);
    await tester.tap(find.text('Шүүлтүүр арилгах'));
    await tester.pumpAndSettle();
    expect(find.text('Олдсонгүй'), findsNothing);
    expect(find.text('YT2026120501CN'), findsOneWidget);
    expect(find.text('LP2026120503CN'), findsOneWidget);
  });

  testWidgets('хугацаагаар шүүх', (tester) async {
    await _pumpApp(tester, _seeded());
    final provider = Provider.of<AdminShipmentsProvider>(
      tester.element(find.text('БҮХ АЧАА')),
      listen: false,
    );

    expect(find.text('Бүх хугацаа'), findsOneWidget);
    provider.setDateRange(DateTime(2026, 12, 16), DateTime(2026, 12, 17));
    await tester.pumpAndSettle();

    expect(find.text('12-р сар 16–17'), findsOneWidget);
    expect(find.text('LP2026120503CN'), findsOneWidget);
    expect(find.text('AB20261220XX'), findsOneWidget);
    expect(find.text('YT2026120501CN'), findsNothing);
    expect(find.text('Бүртгүүлсэн 0'), findsOneWidget);

    // «×» → бүх хугацаа.
    await tester.tap(find.bySemanticsLabel('Хугацаа арилгах'));
    await tester.pumpAndSettle();
    expect(find.text('Бүх хугацаа'), findsOneWidget);
    expect(find.text('YT2026120501CN'), findsOneWidget);
  });

  testWidgets('дэлгэрэнгүй: агуулахад → жинлэх → тээвэрлэх', (tester) async {
    final repo = _seeded();
    await _pumpApp(tester, repo);

    await tester.tap(find.text('YT2026120501CN'));
    await tester.pumpAndSettle();
    expect(find.text('Бат-Эрдэнэ'), findsOneWidget);
    expect(find.text('Жин ба үнэ'), findsOneWidget);

    // «Бүртгүүлсэн»: жин оруулахгүй.
    final field = find.byType(TextFormField);
    expect(tester.widget<TextFormField>(field).enabled, isFalse);
    expect(find.text('Ачаа агуулахад ирсний дараа жинлэнэ.'), findsOneWidget);

    // Дараагийн төлөв → баталгаажуулах.
    await tester.tap(find.text('Дараагийн төлөв: Агуулахад ирсэн →'));
    await tester.pumpAndSettle();
    expect(find.text('Төлөв солих уу?'), findsOneWidget);
    await tester.tap(find.text('Шилжүүлэх'));
    await tester.pumpAndSettle();
    expect(repo.items.first.status, ShipmentStatus.atWarehouse);

    // Дүрэм зөрчвөл алдаа: жинлээгүй ачааг тээвэрлэхгүй.
    final nextButton = find.widgetWithText(
      FilledButton,
      'Дараагийн төлөв: Тээвэрлэж байна →',
    );
    await tester.tap(nextButton);
    await tester.pumpAndSettle();
    expect(find.text('Жинлээгүй ачааг тээвэрлэх боломжгүй.'), findsOneWidget);
    expect(find.text('Төлөв солих уу?'), findsNothing); // цонх гарахгүй
    expect(repo.items.first.status, ShipmentStatus.atWarehouse);

    // Буруу жин → validator.
    expect(tester.widget<TextFormField>(field).enabled, isTrue);
    await tester.tap(find.text('Жин хадгалах'));
    await tester.pumpAndSettle();
    expect(find.text('Жингээ оруулна уу'), findsOneWidget);

    // Бичих үед үнэ шууд тооцогдоно (хадгалахаас өмнө).
    await tester.enterText(field, '2,5');
    await tester.pump();
    expect(find.text('7,500₮'), findsOneWidget);
    expect(repo.items.first.weightKg, isNull);

    await tester.tap(find.text('Жин хадгалах'));
    await tester.pumpAndSettle();
    expect(find.text('Жин хадгалагдлаа'), findsOneWidget);
    expect(find.text('Жинлээгүй ачааг тээвэрлэх боломжгүй.'), findsNothing);
    expect(repo.items.first.weightKg, 2.5);
    expect(repo.items.first.priceMnt, 7500);
    expect(find.text('Жин шинэчлэх'), findsOneWidget);

    // Одоо тээвэрлэж болно.
    await tester.tap(nextButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Шилжүүлэх'));
    await tester.pumpAndSettle();
    expect(repo.items.first.status, ShipmentStatus.inTransit);
    expect(tester.widget<TextFormField>(field).enabled, isFalse);
    expect(find.text('Жин хадгалах'), findsNothing);

    // Жагсаалт руу буцахад карт шинэчлэгдсэн.
    await tester.tap(find.byTooltip('Буцах'));
    await tester.pumpAndSettle();
    expect(find.text('2.5 кг · 7,500₮'), findsOneWidget);
    expect(find.text('Бүртгүүлсэн 1'), findsOneWidget);
    expect(find.text('Тээвэрлэж 2'), findsOneWidget);
  });

  testWidgets('олгосон ачаанд дараагийн төлөвгүй', (tester) async {
    await _pumpApp(tester, _seeded());
    await tester.tap(find.text('AB20261220XX'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Дараагийн төлөв'), findsNothing);
    expect(find.text('Ачаа олгогдсон. Хүргэлт дууссан.'), findsOneWidget);
    expect(find.text('4 кг'), findsNothing); // талбарт «4»
    expect(find.text('12,000₮'), findsOneWidget);
  });
}
