import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:weightlifting_tracker/core/database/database_helper.dart';
import 'package:weightlifting_tracker/core/database/set_dao.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database db;
  late SetDao setDao;

  setUp(() async {
    db = await DatabaseHelper.openInMemoryForTest();
    setDao = SetDao();
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'falls back to last session with logged sets when previous week skipped the exercise (0 sets)',
    () async {
      // 2 weeks ago: user performed Pull Over (2 sets)
      final s1 = await db.insert('sessions', {
        'date': '2026-11-25',
        'name': 'Pull',
        'created_at': 1000,
      });
      final e1 = await db.insert('exercises', {
        'session_id': s1,
        'name': 'Pull Over',
        'order_index': 0,
      });
      await db.insert('sets', {
        'exercise_id': e1,
        'set_number': 1,
        'weight_kg': 25.0,
        'reps': 12,
        'created_at': 1001,
        'is_warmup': 0,
      });
      await db.insert('sets', {
        'exercise_id': e1,
        'set_number': 2,
        'weight_kg': 25.0,
        'reps': 10,
        'created_at': 1002,
        'is_warmup': 0,
      });

      // Last week: user started Pull routine, so Pull Over exists in exercises with 0 sets
      final s2 = await db.insert('sessions', {
        'date': '2026-12-02',
        'name': 'Pull',
        'created_at': 2000,
      });
      await db.insert('exercises', {
        'session_id': s2,
        'name': 'Pull Over',
        'order_index': 0,
      });

      final detailed = await setDao.getLastSessionSetsDetailedForExercise(
        'Pull Over',
        '2026-12-09',
        dbOverride: db,
      );
      expect(detailed.length, 2);
      expect(detailed[0], (weight: 25.0, reps: 12, isWarmup: false));
      expect(detailed[1], (weight: 25.0, reps: 10, isWarmup: false));

      final working = await setDao.getLastSessionSetsForExercise(
        'Pull Over',
        '2026-12-09',
        dbOverride: db,
      );
      expect(working.length, 2);
      expect(working[0], (weight: 25.0, reps: 12));
      expect(working[1], (weight: 25.0, reps: 10));
    },
  );

  test(
    'getLastSessionSetsForExercise skips sessions that only had warmup sets',
    () async {
      final s1 = await db.insert('sessions', {
        'date': '2026-11-25',
        'name': 'Push',
        'created_at': 1000,
      });
      final e1 = await db.insert('exercises', {
        'session_id': s1,
        'name': 'Bench Press',
        'order_index': 0,
      });
      await db.insert('sets', {
        'exercise_id': e1,
        'set_number': 1,
        'weight_kg': 60.0,
        'reps': 8,
        'created_at': 1001,
        'is_warmup': 0,
      });

      final s2 = await db.insert('sessions', {
        'date': '2026-12-02',
        'name': 'Push',
        'created_at': 2000,
      });
      final e2 = await db.insert('exercises', {
        'session_id': s2,
        'name': 'Bench Press',
        'order_index': 0,
      });
      await db.insert('sets', {
        'exercise_id': e2,
        'set_number': 1,
        'weight_kg': 20.0,
        'reps': 15,
        'created_at': 2001,
        'is_warmup': 1,
      });

      final working = await setDao.getLastSessionSetsForExercise(
        'Bench Press',
        '2026-12-09',
        dbOverride: db,
      );
      expect(working, [(weight: 60.0, reps: 8)]);
    },
  );
}
