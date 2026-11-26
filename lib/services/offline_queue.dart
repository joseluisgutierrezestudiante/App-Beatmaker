import 'package:sqflite/sqflite.dart';

import '../models/offline_change.dart';

abstract class OfflineQueue {
  Future<int> enqueue({
    required String method,
    required String path,
    Object? body,
  });

  Future<List<OfflineChange>> pending();

  Future<void> remove(int id);

  Future<int> countPending();
}

class SqfliteOfflineQueue implements OfflineQueue {
  SqfliteOfflineQueue({this.fileName = 'beatmaker_offline.db'});

  static const String table = 'pending_changes';

  final String fileName;
  Future<Database>? _database;

  Future<Database> get database => _database ??= _open();

  Future<Database> _open() async {
    final directory = await getDatabasesPath();
    return openDatabase(
      '$directory/$fileName',
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE $table ('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'method TEXT NOT NULL, '
          'path TEXT NOT NULL, '
          'body TEXT, '
          'created_at TEXT NOT NULL)',
        );
      },
    );
  }

  @override
  Future<int> enqueue({
    required String method,
    required String path,
    Object? body,
  }) async {
    final db = await database;
    return db.insert(
      table,
      OfflineChange.create(method: method, path: path, body: body).toMap(),
    );
  }

  @override
  Future<List<OfflineChange>> pending() async {
    final db = await database;
    final rows = await db.query(table, orderBy: 'id ASC');
    return rows.map(OfflineChange.fromMap).toList();
  }

  @override
  Future<void> remove(int id) async {
    final db = await database;
    await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<int> countPending() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS count FROM $table');
    return (result.first['count'] as int?) ?? 0;
  }
}
