import 'package:sqflite/sqflite.dart';

abstract final class AppDatabase {
  static const int _version = 1;

  static Future<Database> open() async {
    final directory = await getDatabasesPath();
    return openDatabase(
      '$directory/ramadan_app.db',
      version: _version,
      onCreate: _create,
    );
  }

  static Future<void> _create(Database db, int version) async {
    final batch = db.batch()
      ..execute('''
        CREATE TABLE content_bundles (
          name TEXT PRIMARY KEY,
          version INTEGER NOT NULL,
          payload TEXT NOT NULL
        )''')
      ..execute('''
        CREATE TABLE quiz_answers (
          hijri_year INTEGER NOT NULL,
          day INTEGER NOT NULL,
          question_id TEXT NOT NULL,
          chosen INTEGER NOT NULL,
          correct INTEGER NOT NULL,
          PRIMARY KEY (hijri_year, day)
        )''')
      ..execute('''
        CREATE TABLE my_duas (
          id TEXT PRIMARY KEY,
          text TEXT NOT NULL,
          moment TEXT,
          created_at INTEGER NOT NULL
        )''')
      ..execute('''
        CREATE TABLE dhikr_progress (
          date TEXT NOT NULL,
          prayer TEXT NOT NULL,
          item_id TEXT NOT NULL,
          count INTEGER NOT NULL,
          PRIMARY KEY (date, prayer, item_id)
        )''')
      ..execute('''
        CREATE TABLE contact_outbox (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          email TEXT NOT NULL,
          message TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )''');
    await batch.commit(noResult: true);
  }
}
