import 'dart:convert';

import 'package:sqflite/sqflite.dart';

/// Proyecto local: entidad estructurada en SQLite, separada del estado RAM.
class ProjectRecord {
  const ProjectRecord({
    required this.id,
    required this.name,
    required this.payload,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final Map<String, dynamic> payload;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'payload': jsonEncode(payload),
    'updated_at': updatedAt.millisecondsSinceEpoch,
  };

  factory ProjectRecord.fromMap(Map<String, dynamic> map) {
    final raw = map['payload'];
    Map<String, dynamic> payload;
    try {
      payload = raw is String
          ? Map<String, dynamic>.from(jsonDecode(raw) as Map)
          : <String, dynamic>{};
    } catch (_) {
      payload = <String, dynamic>{};
    }
    return ProjectRecord(
      id: map['id'] as String,
      name: map['name'] as String,
      payload: payload,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['updated_at'] as int?) ?? 0,
      ),
    );
  }
}

class ProjectStore {
  ProjectStore({
    this._open,
    this._databasePath,
  });

  static const String table = 'projects';
  static const String databaseName = 'beatmaker_projects.db';

  final Future<Database> Function(String path)? _open;
  final Future<String> Function()? _databasePath;
  Database? _database;

  Future<Database> _ensureDatabase() async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;

    final directory = _databasePath?.call() ?? getDatabasesPath();
    final path = '${await directory}/$databaseName';
    final db = await (_open?.call(path) ?? openDatabase(
      path,
      version: 1,
      onCreate: (database, _) => database.execute(
        'CREATE TABLE $table ('
        'id TEXT PRIMARY KEY, '
        'name TEXT NOT NULL, '
        'payload TEXT NOT NULL, '
        'updated_at INTEGER NOT NULL)',
      ),
    ));
    _database = db;
    return db;
  }

  Future<void> save(String id, String name, Map<String, dynamic> payload) async {
    final db = await _ensureDatabase();
    await db.insert(
      table,
      ProjectRecord(
        id: id,
        name: name,
        payload: payload,
        updatedAt: DateTime.now().toUtc(),
      ).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ProjectRecord>> list() async {
    final db = await _ensureDatabase();
    final rows = await db.query(table, orderBy: 'updated_at DESC');
    return [
      for (final row in rows) ProjectRecord.fromMap(row),
    ];
  }

  Future<void> delete(String id) async {
    final db = await _ensureDatabase();
    await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }
}
