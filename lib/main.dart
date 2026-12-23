import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/local/app_database.dart';
import 'data/local/session_storage.dart';
import 'data/local/shipment_sync_store.dart';
import 'data/remote/firestore_shipment_remote.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'data/repositories/shipment_repository.dart';
import 'data/repositories/synced_shipment_repository.dart';
import 'firebase_options.dart';
import 'state/admin_shipments_provider.dart';
import 'state/auth_provider.dart';
import 'state/user_shipments_provider.dart';
import 'ui/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Хоосон цагаан дэлгэцийн оронд шалтгааныг харуулна (жишээ нь
    // `flutterfire configure` хийгдээгүй платформ дээр ажиллуулсан).
    runApp(_StartupError('$e'));
    return;
  }

  // Өгөгдлийн давхарга: SQLite (төхөөрөмж) + Firebase (сервер).
  final database = await AppDatabase.open();
  final prefs = await SharedPreferences.getInstance();
  final authRepository = FirebaseAuthRepository(
    SqliteAuthRepository(database),
    FirebaseAuth.instance,
    FirebaseFirestore.instance,
  );
  // Ачаа: SQLite + Firestore (синк). Rules: firestore.rules.
  final ShipmentRepository shipmentRepository = SyncedShipmentRepository(
    SqliteShipmentRepository(database),
    ShipmentSyncStore(database),
    FirestoreShipmentRemote(FirebaseFirestore.instance, FirebaseAuth.instance),
  );

  // Төлвийн давхарга. restoreSession() дуустал splash харагдана.
  final auth = AuthProvider(authRepository, SessionStorage(prefs))
    ..restoreSession();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        // Дэлгэрэнгүй дэлгэц өөрийн provider-оо үүсгэхдээ repository-г эндээс авна.
        Provider<ShipmentRepository>.value(value: shipmentRepository),
        // Нэвтэрсэн хэрэглэгч солигдох бүрт жагсаалт шинэчлэгдэнэ.
        ChangeNotifierProxyProvider<AuthProvider, UserShipmentsProvider>(
          create: (_) => UserShipmentsProvider(shipmentRepository),
          update: (_, auth, shipments) => shipments!..setUser(auth.user),
        ),
        // Админ нэвтэрсэн үед бүх ачааг ачаална.
        ChangeNotifierProxyProvider<AuthProvider, AdminShipmentsProvider>(
          create: (_) => AdminShipmentsProvider(shipmentRepository),
          update: (_, auth, shipments) => shipments!..setUser(auth.user),
        ),
      ],
      child: const CargoApp(),
    ),
  );
}

/// Firebase эхлүүлж чадаагүй үеийн дэлгэц.
class _StartupError extends StatelessWidget {
  const _StartupError(this.details);

  final String details;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Firebase эхэлсэнгүй',
                  style: AppText.section,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Энэ платформд Firebase тохируулагдаагүй байж магадгүй. '
                  '`flutterfire configure` ажиллуулна уу.',
                  style: AppText.subtitle,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                SelectableText(
                  details,
                  style: AppText.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
