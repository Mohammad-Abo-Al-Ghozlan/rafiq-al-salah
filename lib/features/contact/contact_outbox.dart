import 'package:sqflite/sqflite.dart';

import 'contact_message.dart';

abstract interface class ContactOutbox {
  Future<void> put(ContactMessage message);
  Future<void> remove(String id);
  Future<List<ContactMessage>> pending();
}

class SqliteContactOutbox implements ContactOutbox {
  SqliteContactOutbox(this._db);

  final Database _db;

  @override
  Future<void> put(ContactMessage message) async {
    await _db.insert('contact_outbox', {
      'id': message.id,
      'name': message.name,
      'email': message.email,
      'message': message.message,
      'created_at': message.createdAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> remove(String id) async {
    await _db.delete('contact_outbox', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<ContactMessage>> pending() async {
    final rows = await _db.query('contact_outbox', orderBy: 'created_at');
    return [
      for (final row in rows)
        ContactMessage(
          id: row['id']! as String,
          name: row['name']! as String,
          email: row['email']! as String,
          message: row['message']! as String,
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            row['created_at']! as int,
            isUtc: true,
          ),
        ),
    ];
  }
}
