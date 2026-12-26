import 'package:sqflite/sqflite.dart';

import '../../core/dates.dart';
import '../prayer_times/domain/prayer.dart';

abstract interface class DhikrProgressRepository {
  Future<Map<String, int>> load(DateTime date, Prayer prayer);
  Future<void> save(DateTime date, Prayer prayer, String itemId, int count);
  Future<void> clear(DateTime date, Prayer prayer);
}

class SqliteDhikrProgressRepository implements DhikrProgressRepository {
  SqliteDhikrProgressRepository(this._db);

  static const int _keepDays = 7;

  final Database _db;

  @override
  Future<Map<String, int>> load(DateTime date, Prayer prayer) async {
    // Old sessions can never be resumed, so they are dropped here.
    await _db.delete(
      'dhikr_progress',
      where: 'date < ?',
      whereArgs: [dateKey(addDays(date, -_keepDays))],
    );
    final rows = await _db.query(
      'dhikr_progress',
      where: 'date = ? AND prayer = ?',
      whereArgs: [dateKey(date), prayer.name],
    );
    return {
      for (final row in rows) row['item_id']! as String: row['count']! as int,
    };
  }

  @override
  Future<void> save(
    DateTime date,
    Prayer prayer,
    String itemId,
    int count,
  ) async {
    await _db.insert('dhikr_progress', {
      'date': dateKey(date),
      'prayer': prayer.name,
      'item_id': itemId,
      'count': count,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> clear(DateTime date, Prayer prayer) async {
    await _db.delete(
      'dhikr_progress',
      where: 'date = ? AND prayer = ?',
      whereArgs: [dateKey(date), prayer.name],
    );
  }
}
