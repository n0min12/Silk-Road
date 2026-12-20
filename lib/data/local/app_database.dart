import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// SQLite өгөгдлийн сан. Схемийн тайлбар: lib/doc/schema.md
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const _fileName = 'silk_road.db';
  static const _version = 1;

  static Future<AppDatabase> open() async {
    final path = join(await getDatabasesPath(), _fileName);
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
        // TODO: Seed the admin account (needs config + password_hasher).
      },
    );
    return AppDatabase._(db);
  }

  static const createStatements = <String>[
    '''
    CREATE TABLE users (
      id            INTEGER PRIMARY KEY AUTOINCREMENT,
      name          TEXT    NOT NULL,
      phone         TEXT    NOT NULL UNIQUE,
      password_hash TEXT    NOT NULL,
      salt          TEXT    NOT NULL,
      role          TEXT    NOT NULL DEFAULT 'user'
                    CHECK (role IN ('user', 'admin')),
      created_at    TEXT    NOT NULL
    )''',
    '''
    CREATE TABLE shipments (
      id            INTEGER PRIMARY KEY AUTOINCREMENT,
      owner_id      INTEGER NOT NULL
                    REFERENCES users(id) ON DELETE CASCADE,
      tracking_code TEXT    NOT NULL UNIQUE,
      description   TEXT    NOT NULL,
      weight_kg     REAL,
      price_mnt     INTEGER,
      status        TEXT    NOT NULL DEFAULT 'registered',
      created_at    TEXT    NOT NULL,
      updated_at    TEXT    NOT NULL
    )''',
    '''
    CREATE TABLE status_history (
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      shipment_id INTEGER NOT NULL
                  REFERENCES shipments(id) ON DELETE CASCADE,
      status      TEXT    NOT NULL,
      changed_at  TEXT    NOT NULL
    )''',
    'CREATE INDEX idx_shipments_owner ON shipments(owner_id)',
    'CREATE INDEX idx_history_shipment ON status_history(shipment_id)',
  ];

  Future<void> close() => db.close();
}
