import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/local/app_database.dart';
import 'data/local/session_storage.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'data/repositories/shipment_repository.dart';
import 'firebase_options.dart';
import 'state/auth_provider.dart';
import 'state/user_shipments_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Өгөгдлийн давхарга: SQLite (төхөөрөмж) + Firebase (сервер).
  final database = await AppDatabase.open();
  final prefs = await SharedPreferences.getInstance();
  final authRepository = FirebaseAuthRepository(
    SqliteAuthRepository(database),
    FirebaseAuth.instance,
    FirebaseFirestore.instance,
  );
  final shipmentRepository = SqliteShipmentRepository(database);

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
        // TODO (өдөр 4): AdminShipmentsProvider.
      ],
      child: const CargoApp(),
    ),
  );
}
