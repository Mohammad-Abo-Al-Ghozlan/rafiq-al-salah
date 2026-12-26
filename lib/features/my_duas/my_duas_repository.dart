import 'package:sqflite/sqflite.dart';

import 'my_dua.dart';

abstract interface class MyDuasRepository {
  Future<List<MyDua>> all();
  Future<void> save(MyDua dua);
  Future<void> delete(String id);
}

class SqliteMyDuasRepository implements MyDuasRepository {
  SqliteMyDuasRepository(this._db);

  final Database _db;

  @override
  Future<List<MyDua>> all() async {
    final rows = await _db.query('my_duas', orderBy: 'created_at DESC');
    return [
      for (final row in rows)
        MyDua(
          id: row['id']! as String,
          text: row['text']! as String,
          moment: DuaMoment.tryParse(row['moment']),
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            row['created_at']! as int,
            isUtc: true,
          ),
        ),
    ];
  }

  @override
  Future<void> save(MyDua dua) async {
    await _db.insert('my_duas', {
      'id': dua.id,
      'text': dua.text,
      'moment': dua.moment?.name,
      'created_at': dua.createdAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> delete(String id) async {
    await _db.delete('my_duas', where: 'id = ?', whereArgs: [id]);
  }
}
