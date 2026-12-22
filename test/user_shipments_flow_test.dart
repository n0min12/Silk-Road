import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:silk_road/core/errors.dart';
import 'package:silk_road/data/local/session_storage.dart';
import 'package:silk_road/data/repositories/auth_repository.dart';
import 'package:silk_road/data/repositories/shipment_repository.dart';
import 'package:silk_road/domain/models/app_user.dart';
import 'package:silk_road/domain/models/shipment.dart';
import 'package:silk_road/domain/models/shipment_status.dart';
import 'package:silk_road/domain/models/status_history.dart';
import 'package:silk_road/router/app_router.dart';
import 'package:silk_road/state/auth_provider.dart';
import 'package:silk_road/state/user_shipments_provider.dart';
import 'package:silk_road/ui/theme/app_theme.dart';

final _user = AppUser(
  id: 1,
  name: 'Бат-Эрдэнэ',
  phone: '99112233',
  role: UserRole.user,
  createdAt: DateTime(2026),
);

class _AuthRepo implements AuthRepository {
  @override
  Future<AppUser> login({
    required String phone,
    required String password,
  }) async => _user;
  @override
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) => throw UnimplementedError();
  @override
  Future<AppUser?> findById(int id) async => id == _user.id ? _user : null;
  @override
  Future<void> logout() async {}
}

/// SQLite-гүй, санах ойн repository (дүрмүүдийг SqliteShipmentRepository-ийн
/// тест шалгадаг; энд зөвхөн UI урсгал).
class _MemoryRepo implements ShipmentRepository {
  final _items = <Shipment>[];
  var _nextId = 1;

  @override
  Future<List<Shipment>> listByOwner(int ownerId) async =>
      _items.where((s) => s.ownerId == ownerId).toList().reversed.toList();

  @override
  Future<Shipment?> findById(int id) async =>
      _items.where((s) => s.id == id).firstOrNull;

  @override
  Future<List<StatusHistory>> history(int shipmentId) async => [
    StatusHistory(
      id: shipmentId,
      shipmentId: shipmentId,
      status: ShipmentStatus.registered,
      changedAt: DateTime(2026, 12, 18, 9, 30),
    ),
  ];

  @override
  Future<Shipment> create({
    required AppUser owner,
    required String trackingCode,
    required String description,
  }) async {
    final code = SqliteShipmentRepository.normalizeCode(trackingCode);
    if (_items.any((s) => s.trackingCode == code)) {
      throw const RuleViolation('Энэ трак код бүртгэлтэй байна.');
    }
    final s = Shipment(
      id: _nextId++,
      ownerId: owner.id,
      trackingCode: code,
      description: description.trim(),
      status: ShipmentStatus.registered,
      createdAt: DateTime(2026, 12, 18),
      updatedAt: DateTime(2026, 12, 18),
    );
    _items.add(s);
    return s;
  }

  @override
  Future<Shipment> updateDescription({
    required AppUser actor,
    required int id,
    required String description,
  }) async {
    final i = _items.indexWhere((s) => s.id == id);
    return _items[i] = _items[i].copyWith(description: description.trim());
  }

  @override
  Future<void> delete({required AppUser actor, required int id}) async =>
      _items.removeWhere((s) => s.id == id);
}

Future<void> _pumpApp(WidgetTester tester, _MemoryRepo repo) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final auth = AuthProvider(_AuthRepo(), SessionStorage(prefs));
  await auth.login(phone: _user.phone, password: 'x');
  await auth.restoreSession();
  final router = createRouter(auth)..go(Routes.user);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        Provider<ShipmentRepository>.value(value: repo),
        ChangeNotifierProxyProvider<AuthProvider, UserShipmentsProvider>(
          create: (_) => UserShipmentsProvider(repo),
          update: (_, auth, p) => p!..setUser(auth.user),
        ),
      ],
      child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('жагсаалт → нэмэх → дэлгэрэнгүй → засах → устгах', (
    tester,
  ) async {
    final repo = _MemoryRepo();
    await _pumpApp(tester, repo);

    // Хоосон төлөв.
    expect(find.text('Ачаа бүртгэгдээгүй байна'), findsOneWidget);

    // Нэмэх: эхлээд буруу утгаар validator шалгана.
    await tester.tap(find.text('Ачаа нэмэх'));
    await tester.pumpAndSettle();
    expect(find.text('ШИНЭ АЧАА'), findsOneWidget);
    await tester.tap(find.text('Хадгалах'));
    await tester.pumpAndSettle();
    expect(find.text('Трак кодоо оруулна уу'), findsOneWidget);
    expect(find.text('Барааны тайлбараа оруулна уу'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'yt2026120501cn');
    await tester.enterText(find.byType(TextFormField).at(1), 'Гутал, 2 хос');
    await tester.tap(find.text('Хадгалах'));
    await tester.pumpAndSettle();

    // Жагсаалтад том үсгээр гарна.
    expect(find.text('YT2026120501CN'), findsOneWidget);
    expect(find.text('Гутал, 2 хос'), findsOneWidget);
    expect(find.text('Жинлээгүй'), findsOneWidget);

    // Дэлгэрэнгүй: «Бүртгүүлсэн» тул Засах/Устгах харагдана.
    await tester.tap(find.text('YT2026120501CN'));
    await tester.pumpAndSettle();
    expect(find.text('Хүргэлтийн явц'), findsOneWidget);
    expect(find.text('Засах'), findsOneWidget);
    expect(find.text('Устгах'), findsOneWidget);

    // Засах: трак код түгжигдсэн, тайлбар засагдана.
    await tester.tap(find.text('Засах'));
    await tester.pumpAndSettle();
    expect(find.text('АЧАА ЗАСАХ'), findsOneWidget);
    final codeField = tester.widget<TextFormField>(
      find.byType(TextFormField).at(0),
    );
    expect(codeField.enabled, isFalse);
    await tester.enterText(find.byType(TextFormField).at(1), 'Гутал, 3 хос');
    await tester.tap(find.text('Хадгалах'));
    await tester.pumpAndSettle();
    expect(
      find.text('Гутал, 3 хос'),
      findsOneWidget,
    ); // дэлгэрэнгүй шинэчлэгдсэн

    // Устгах: баталгаажуулалтын дараа нүүр рүү буцаж, хоосон болно.
    await tester.tap(find.text('Устгах'));
    await tester.pumpAndSettle();
    expect(find.text('Ачааг устгах уу?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Устгах'));
    await tester.pumpAndSettle();
    expect(find.text('Ачаа бүртгэгдээгүй байна'), findsOneWidget);
    expect(await repo.listByOwner(_user.id), isEmpty);
  });

  testWidgets('давхар трак кодонд алдаа харуулна', (tester) async {
    final repo = _MemoryRepo();
    await repo.create(owner: _user, trackingCode: 'AAAA1111', description: 'x');
    await _pumpApp(tester, repo);

    await tester.tap(find.byType(FilledButton).last); // «+ Ачаа нэмэх»
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'aaaa1111');
    await tester.enterText(find.byType(TextFormField).at(1), 'Ном');
    await tester.tap(find.text('Хадгалах'));
    await tester.pumpAndSettle();

    expect(find.text('Энэ трак код бүртгэлтэй байна.'), findsOneWidget);
    expect(find.text('ШИНЭ АЧАА'), findsOneWidget); // формоос гараагүй
  });

  testWidgets('явж буй ачаанд Засах/Устгах харагдахгүй', (tester) async {
    final repo = _MemoryRepo();
    final s = await repo.create(
      owner: _user,
      trackingCode: 'AAAA1111',
      description: 'x',
    );
    repo._items[0] = s.copyWith(
      status: ShipmentStatus.inTransit,
      weightKg: 2.5,
      priceMnt: 7500,
    );
    await _pumpApp(tester, repo);

    await tester.tap(find.text('AAAA1111'));
    await tester.pumpAndSettle();
    expect(find.text('Засах'), findsNothing);
    expect(find.text('Устгах'), findsNothing);
    expect(find.text('2.5 кг'), findsOneWidget);
    expect(find.text('7,500₮'), findsWidgets);

    // URL-аар засах руу орсон ч форм нээгдэхгүй.
    GoRouter.of(tester.element(find.byType(Scaffold).last))
        .go(Routes.editShipment(s.id));
    await tester.pumpAndSettle();
    expect(find.text('АЧАА ЗАСАХ'), findsNothing);
    expect(find.text('Алдаа гарлаа'), findsOneWidget);
  });
}
