import 'package:sqflite/sqflite.dart';

class QuizAnswer {
  const QuizAnswer({
    required this.day,
    required this.questionId,
    required this.chosen,
    required this.correct,
  });

  final int day;
  final String questionId;
  final int chosen;
  final bool correct;
}

abstract interface class QuizRepository {
  Future<List<QuizAnswer>> answers(int hijriYear);

  /// Saves the first answer of a day. Later attempts are ignored.
  Future<void> save(int hijriYear, QuizAnswer answer);
}

class SqliteQuizRepository implements QuizRepository {
  SqliteQuizRepository(this._db);

  final Database _db;

  @override
  Future<List<QuizAnswer>> answers(int hijriYear) async {
    final rows = await _db.query(
      'quiz_answers',
      where: 'hijri_year = ?',
      whereArgs: [hijriYear],
      orderBy: 'day',
    );
    return [
      for (final row in rows)
        QuizAnswer(
          day: row['day']! as int,
          questionId: row['question_id']! as String,
          chosen: row['chosen']! as int,
          correct: row['correct'] == 1,
        ),
    ];
  }

  @override
  Future<void> save(int hijriYear, QuizAnswer answer) async {
    await _db.insert('quiz_answers', {
      'hijri_year': hijriYear,
      'day': answer.day,
      'question_id': answer.questionId,
      'chosen': answer.chosen,
      'correct': answer.correct ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }
}

/// Consecutive answered days up to [today]. A day that is not answered yet
/// does not break the streak until it is over.
int quizStreak(Iterable<int> answeredDays, int? today) {
  if (today == null) return 0;
  final days = answeredDays.toSet();
  var day = days.contains(today) ? today : today - 1;
  var streak = 0;
  while (days.contains(day)) {
    streak++;
    day--;
  }
  return streak;
}
