// README-ийн дэлгэцийн зургууд (docs/screenshots/*.png).
//
// Апп-ын жинхэнэ дэлгэцүүдийг санах ойн хуурамч өгөгдөлтэйгөөр (Firebase,
// SQLite-гүй) 360 × 800 хэмжээнд зурж PNG болгоно:
//
//   flutter test --update-goldens test/screenshots/readme_screenshots.dart
//
// Нэр нь `_test.dart`-аар төгсөөгүй тул `flutter test`-ийн ердийн ажиллагаанд орохгүй.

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

import '../fakes/memory_shipment_repository.dart';

final _user = AppUser(
  id: 1,
  name: 'Бат-Эрдэнэ',
  phone: '99112233',
  role: UserRole.user,
  createdAt: DateTime(2026, 12, 1),
);
final _admin = AppUser(
  id: 100,
  name: 'Админ',
  phone: '99000000',
  role: UserRole.admin,
  createdAt: DateTime(2026, 12, 1),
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
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(File(path).readAsBytesSync());

  for (final family in ['Montserrat', 'Manrope']) {
    final loader = FontLoader(family);
    for (final f in Directory('assets/fonts').listSync()) {
      if (f.uri.pathSegments.last.startsWith(family)) {
        loader.addFont(read(f.path));
      }
    }
    await loader.load();
  }

  // Material дүрсүүд: Flutter SDK-ийн кэшээс (flutter_tester-ийн замаас олно).
  final exe = Platform.resolvedExecutable;
  final cache = exe.substring(
    0,
    exe.indexOf('/bin/cache/') + '/bin/cache'.length,
  );
  await (FontLoader('MaterialIcons')..addFont(
        read('$cache/artifacts/material_fonts/MaterialIcons-Regular.otf'),
      ))
      .load();

  // Доод цэсний emoji: утсан дээр системийн фонт, энд macOS-ийн emoji фонт.
  await (FontLoader(
    'AppleColorEmoji',
  )..addFont(read('/System/Library/Fonts/Apple Color Emoji.ttc'))).load();
}

/// Апп-ын theme, emoji-д зориулсан fallback фонттой (зөвхөн энэ скриптэд).
ThemeData _theme() {
  final theme = buildAppTheme();
  const fallback = ['AppleColorEmoji'];
  return theme.copyWith(
    textTheme: theme.textTheme.apply(fontFamilyFallback: fallback),
  );
}

/// Ноорог зурагтай (lib/doc/cargo_sketch.png) төстэй өгөгдөл. Төлвийг
/// repository-ээр нэг нэгээр урагшлуулж, түүхэнд бодит огноо бичигдэнэ.
Future<MemoryShipmentRepository> _sampleData() async {
  final repo = MemoryShipmentRepository(
    owners: {1: ('Бат-Эрдэнэ', '99112233'), 2: ('Энхжин', '95110204')},
  );

  Future<void> make({
    required int owner,
    required String code,
    required String description,
    required DateTime at,
    ShipmentStatus until = ShipmentStatus.registered,
    double? weightKg,
  }) async {
    repo.now = at;
    final s = repo.seed(
      ownerId: owner,
      code: code,
      description: description,
      createdAt: at,
    );
    var t = at;
    while (repo.items.firstWhere((x) => x.id == s.id).status != until) {
      final current = repo.items.firstWhere((x) => x.id == s.id).status;
      t = t.add(const Duration(days: 1, hours: 5, minutes: 17));
      repo.now = t;
      await repo.changeStatus(actor: _admin, id: s.id, to: current.next!);
      if (current.next == ShipmentStatus.atWarehouse && weightKg != null) {
        await repo.setWeight(actor: _admin, id: s.id, weightKg: weightKg);
      }
    }
  }

  await make(
    owner: 1,
    code: 'SF2026121502CN',
    description: 'Ном, 3 ширхэг',
    at: DateTime(2026, 12, 15, 11, 40),
    until: ShipmentStatus.delivered,
    weightKg: 0.9,
  );
  await make(
    owner: 2,
    code: 'YT2026121809CN',
    description: 'Хүүхдийн хувцас',
    at: DateTime(2026, 12, 16, 14, 5),
    until: ShipmentStatus.atWarehouse,
  );
  await make(
    owner: 1,
    code: 'YT2026120501CN',
    description: 'Гутал, 2 хос',
    at: DateTime(2026, 12, 18, 10, 24),
    until: ShipmentStatus.inTransit,
    weightKg: 2.5,
  );
  await make(
    owner: 1,
    code: 'LP2026121802CN',
    description: 'Гэр ахуйн хэрэгсэл',
    at: DateTime(2026, 12, 19, 9, 12),
    until: ShipmentStatus.arrivedUb,
    weightKg: 4.2,
  );
  await make(
    owner: 1,
    code: 'SF2026122108CN',
    description: 'Дулаан хүрэм',
    at: DateTime(2026, 12, 21, 16, 32),
  );
  return repo;
}

Future<void> _shoot(
  WidgetTester tester,
  AppUser? who,
  String location,
  String file,
) async {
  SharedPreferences.setMockInitialValues({});
  final auth = AuthProvider(
    _AuthRepo(who),
    SessionStorage(await SharedPreferences.getInstance()),
  );
  if (who != null) await auth.login(phone: who.phone, password: 'x');
  await auth.restoreSession();
  final repo = await _sampleData();
  final router = createRouter(auth)..go(location);

  tester.view.physicalSize = const Size(360, 800) * 2;
  tester.view.devicePixelRatio = 2;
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
        debugShowCheckedModeBanner: false,
        theme: _theme(),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();

  // Зургийг (дүр) тестийн орчинд жинхэнээр уншиж задлах.
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pumpAndSettle();

  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('../../docs/screenshots/$file.png'),
  );
}

void main() {
  setUpAll(_loadFonts);

  final shots = <String, (AppUser?, String)>{
    '1_login': (null, Routes.login),
    '2_user_home': (_user, Routes.user),
    '3_new_shipment': (_user, Routes.newShipment),
    '4_user_detail': (_user, Routes.shipment(3)),
    '5_admin_home': (_admin, Routes.admin),
    '6_admin_weigh': (_admin, Routes.adminShipment(2)),
  };

  for (final MapEntry(key: file, value: (who, location)) in shots.entries) {
    testWidgets(file, (tester) => _shoot(tester, who, location, file));
  }
}
