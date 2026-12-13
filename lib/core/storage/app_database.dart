import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// The single on-device SQLite database. Two small tables, both partitioned
/// by `owner` (the signed-in user's id) so accounts never see each other's
/// data:
///
///  * kv     : latest known copy of each server resource (plan, nutrition day,
///             progress...) stored as JSON. This is what the screens read, so
///             they work without a connection.
///  * outbox : changes made by the user that still have to be sent.
///
/// Owner '' is used for app-level data that exists before anyone signs in.
class AppDatabase {
  AppDatabase({this.fileName = 'forma.db'});

  final String fileName;
  Future<Database>? _opening;

  static const globalOwner = '';

  Future<Database> get instance => _opening ??= _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, fileName),
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE kv(
            owner      TEXT    NOT NULL,
            key        TEXT    NOT NULL,
            json       TEXT    NOT NULL,
            updated_at INTEGER NOT NULL,
            PRIMARY KEY(owner, key)
          )''');
        await db.execute('''
          CREATE TABLE outbox(
            id         INTEGER PRIMARY KEY AUTOINCREMENT,
            owner      TEXT    NOT NULL,
            op_key     TEXT    NOT NULL,
            kind       TEXT    NOT NULL,
            payload    TEXT    NOT NULL,
            created_at INTEGER NOT NULL,
            attempts   INTEGER NOT NULL DEFAULT 0,
            last_error TEXT
          )''');
        await db.execute('CREATE INDEX idx_outbox_owner ON outbox(owner, id)');
      },
    );
  }

  /// Changes of [owner] not yet sent to the server.
  Future<int> pendingCount(String owner) async {
    final db = await instance;
    final r = await db.rawQuery('SELECT COUNT(*) FROM outbox WHERE owner = ?', [
      owner,
    ]);
    return Sqflite.firstIntValue(r) ?? 0;
  }

  /// Removes everything stored for one user (explicit log out).
  Future<void> wipeOwner(String owner) async {
    final db = await instance;
    await db.delete('kv', where: 'owner = ?', whereArgs: [owner]);
    await db.delete('outbox', where: 'owner = ?', whereArgs: [owner]);
  }
}
