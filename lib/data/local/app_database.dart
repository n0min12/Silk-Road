import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/config.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/shipment_status.dart';
import 'password_hasher.dart';

/// SQLite өгөгдлийн сан. Схемийн тайлбар: lib/doc/schema.md
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const _fileName = 'silk_road.db';
  static const _version = 3;

  /// [path]-ийг тестэд `inMemoryDatabasePath` болгож дамжуулна.
  static Future<AppDatabase> open({String? path}) async {
    path ??= join(await getDatabasesPath(), _fileName);
    final db = await openDatabase(
      path,
      version: _version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        final batch = db.batch();
        for (final sql in createStatements) {
          batch.execute(sql);
        }
        await batch.commit(noResult: true);
        await _seedAdmin(db);
      },
      onUpgrade: (db, oldVersion, _) async {
        // v2: Firebase Auth-ийн uid-ийг хадгалах багана.
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE users ADD COLUMN firebase_uid TEXT');
        }
        // v3: Firestore-д хадгалагдсан эсэх (ачааны синк).
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE shipments ADD COLUMN synced INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
    );
    return AppDatabase._(db);
  }

  /// 'registered', 'at_warehouse', ... : CHECK constraint-д ашиглана.
  static final _statuses = ShipmentStatus.values
      .map((s) => "'${s.dbValue}'")
      .join(', ');

  static final createStatements = <String>[
    '''
    CREATE TABLE users (
      id            INTEGER PRIMARY KEY AUTOINCREMENT,
      name          TEXT    NOT NULL,
      phone         TEXT    NOT NULL UNIQUE,
      password_hash TEXT    NOT NULL,
      salt          TEXT    NOT NULL,
      role          TEXT    NOT NULL DEFAULT 'user'
                    CHECK (role IN ('user', 'admin')),
      created_at    TEXT    NOT NULL,
      firebase_uid  TEXT
    )''',
    '''
    CREATE TABLE shipments (
      id            INTEGER PRIMARY KEY AUTOINCREMENT,
      owner_id      INTEGER NOT NULL
                    REFERENCES users(id) ON DELETE CASCADE,
      tracking_code TEXT    NOT NULL UNIQUE
                    CHECK (length(tracking_code) BETWEEN 8 AND 20),
      description   TEXT    NOT NULL,
      weight_kg     REAL    CHECK (weight_kg > 0 AND weight_kg <= 1000),
      price_mnt     INTEGER CHECK (price_mnt >= 3000),
      status        TEXT    NOT NULL DEFAULT 'registered'
                    CHECK (status IN ($_statuses)),
      created_at    TEXT    NOT NULL,
      updated_at    TEXT    NOT NULL,
      -- 1: Firestore-д байгаа нь баталгаажсан, 0: зөвхөн төхөөрөмж дээр.
      synced        INTEGER NOT NULL DEFAULT 0
    )''',
    '''
    CREATE TABLE status_history (
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      shipment_id INTEGER NOT NULL
                  REFERENCES shipments(id) ON DELETE CASCADE,
      status      TEXT    NOT NULL CHECK (status IN ($_statuses)),
      changed_at  TEXT    NOT NULL
    )''',
    'CREATE INDEX idx_shipments_owner ON shipments(owner_id)',
    'CREATE INDEX idx_history_shipment ON status_history(shipment_id)',
  ];

  /// Туршилтын админ: зөвхөн өгөгдлийн сан анх үүсэхэд нэг удаа нэмэгдэнэ.
  static Future<void> _seedAdmin(Database db) {
    final salt = PasswordHasher.generateSalt();
    return db.insert('users', {
      'name': AppConfig.adminName,
      'phone': AppConfig.adminPhone,
      'password_hash': PasswordHasher.hash(AppConfig.adminPassword, salt),
      'salt': salt,
      'role': UserRole.admin.dbValue,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> close() => db.close();
}
