import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/viva.dart';

/// Repository pattern: the rest of the app does not know how data is stored.
abstract class VivaRepository {
  Future<List<Viva>> all();
  Future<void> save(Viva viva);
  Future<void> delete(String id);
}

class SqliteVivaRepository implements VivaRepository {
  Database? _db;

  Future<Database> _open() async => _db ??= await openDatabase(
        join(await getDatabasesPath(), 'bravetalk.db'),
        version: 2,
        onCreate: (db, _) => db.execute('CREATE TABLE vivas(id TEXT PRIMARY KEY, title TEXT, details TEXT, language TEXT, attempts TEXT, weak TEXT, card TEXT, extra TEXT)'),
        onUpgrade: (db, from, _) async {
          if (from < 2) await db.execute('ALTER TABLE vivas ADD COLUMN extra TEXT');
        },
      );

  static const _lists = ['attempts', 'weak', 'card'];
  static const _columns = ['id', 'title', 'details', 'language', ..._lists];

  @override
  Future<List<Viva>> all() async => [
        for (final row in await (await _open()).query('vivas', orderBy: 'id'))
          Viva.fromJson({
            ...row,
            for (final k in _lists) k: jsonDecode(row[k] as String),
            ...jsonDecode(row['extra'] as String? ?? '{}') as Map<String, dynamic>,
          })
      ];

  @override
  Future<void> save(Viva viva) async {
    final json = viva.toJson();
    final row = <String, Object?>{
      for (final k in _columns) k: _lists.contains(k) ? jsonEncode(json[k]) : json[k],
      'extra': jsonEncode({for (final e in json.entries) if (!_columns.contains(e.key)) e.key: e.value}),
    };
    await (await _open()).insert('vivas', row, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> delete(String id) async => (await _open()).delete('vivas', where: 'id = ?', whereArgs: [id]);
}

class MemoryVivaRepository implements VivaRepository {
  final _items = <String, Viva>{};
  @override
  Future<List<Viva>> all() async => _items.values.toList();
  @override
  Future<void> save(Viva viva) async => _items[viva.id] = viva;
  @override
  Future<void> delete(String id) async => _items.remove(id);
}
