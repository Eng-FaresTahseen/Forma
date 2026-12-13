import 'dart:convert';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

/// One change waiting to be sent to the server.
class OutboxOp {
  final int id;

  /// Random per operation. Sent as the `Idempotency-Key` header so that if a
  /// request reached the server but the answer was lost, the retry does not
  /// create a duplicate.
  final String opKey;

  /// What to do, e.g. `workout.log`. A handler is registered per kind.
  final String kind;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int attempts;

  const OutboxOp({
    required this.id,
    required this.opKey,
    required this.kind,
    required this.payload,
    required this.createdAt,
    required this.attempts,
  });
}

/// A durable FIFO queue of [OutboxOp] for ONE owner. Order matters (add an
/// exercise, then edit it), so ops are always handled oldest first.
class Outbox {
  Outbox(this._database, this.owner);

  final AppDatabase _database;
  final String owner;

  static final _random = Random.secure();

  static String _newKey() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<OutboxOp> enqueue(String kind, Map<String, dynamic> payload) async {
    final db = await _database.instance;
    final now = DateTime.now();
    final key = _newKey();
    final id = await db.insert('outbox', {
      'owner': owner,
      'op_key': key,
      'kind': kind,
      'payload': jsonEncode(payload),
      'created_at': now.millisecondsSinceEpoch,
      'attempts': 0,
    });
    return OutboxOp(
      id: id,
      opKey: key,
      kind: kind,
      payload: payload,
      createdAt: now,
      attempts: 0,
    );
  }

  /// The next op to send, or null when the queue is empty.
  Future<OutboxOp?> oldest() async {
    final db = await _database.instance;
    final rows = await db.query(
      'outbox',
      where: 'owner = ?',
      whereArgs: [owner],
      orderBy: 'id ASC',
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  Future<int> count() async {
    final db = await _database.instance;
    final r = await db.rawQuery('SELECT COUNT(*) FROM outbox WHERE owner = ?', [
      owner,
    ]);
    return Sqflite.firstIntValue(r) ?? 0;
  }

  Future<void> remove(int id) async {
    final db = await _database.instance;
    await db.delete('outbox', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> recordFailure(int id, String error) async {
    final db = await _database.instance;
    await db.rawUpdate(
      'UPDATE outbox SET attempts = attempts + 1, last_error = ? WHERE id = ?',
      [error, id],
    );
  }

  OutboxOp _fromRow(Map<String, Object?> r) {
    Map<String, dynamic> payload;
    try {
      payload = Map<String, dynamic>.from(
        jsonDecode(r['payload']! as String) as Map,
      );
    } on Object {
      payload = <String, dynamic>{};
    }
    return OutboxOp(
      id: r['id']! as int,
      opKey: r['op_key']! as String,
      kind: r['kind']! as String,
      payload: payload,
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at']! as int),
      attempts: r['attempts']! as int,
    );
  }
}
