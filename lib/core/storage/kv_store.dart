import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'app_database.dart';

/// Reads and writes JSON documents for ONE owner. Repositories use it as
/// their local cache: `put` after every successful server read or local
/// change, `get` to show data instantly (and offline).
class KvStore {
  KvStore(this._database, this.owner);

  final AppDatabase _database;
  final String owner;

  /// Decoded JSON (Map or List) or null when nothing is stored.
  Future<Object?> get(String key) async {
    final db = await _database.instance;
    final rows = await db.query('kv',
        columns: ['json'],
        where: 'owner = ? AND key = ?',
        whereArgs: [owner, key],
        limit: 1);
    if (rows.isEmpty) return null;
    try {
      return jsonDecode(rows.first['json']! as String);
    } on FormatException {
      return null; // damaged row: behave as "not cached"
    }
  }

  Future<Map<String, dynamic>?> getObject(String key) async {
    final v = await get(key);
    return v is Map ? Map<String, dynamic>.from(v) : null;
  }

  Future<void> put(String key, Object json) async {
    final db = await _database.instance;
    await db.insert(
      'kv',
      {
        'owner': owner,
        'key': key,
        'json': jsonEncode(json),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> remove(String key) async {
    final db = await _database.instance;
    await db
        .delete('kv', where: 'owner = ? AND key = ?', whereArgs: [owner, key]);
  }
}
