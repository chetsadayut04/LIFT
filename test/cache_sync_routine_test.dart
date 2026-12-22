import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:weightlifting_tracker/core/database/database_helper.dart';
import 'package:weightlifting_tracker/core/database/routine_dao.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database db;

  setUp(() async {
    db = await DatabaseHelper.openInMemoryForTest();
  });

  tearDown(() async {
    await db.close();
  });

  List<dynamic> remotePayload({
    required List<Map<String, dynamic>> routines,
    required List<Map<String, dynamic>> routineExercises,
    required List<Map<String, dynamic>> routineSets,
  }) =>
      [
        <Map<String, dynamic>>[], // sessions
        <Map<String, dynamic>>[], // exercises
        <Map<String, dynamic>>[], // sets
        <Map<String, dynamic>>[], // exercise_configs
        null, // profile
        <Map<String, dynamic>>[], // weight_logs
        routines,
        routineExercises,
        routineSets,
      ];

  test(
    'preserves unsynced new routine with exercises/sets on upload failure without ID collision',
    () async {
      final localRoutineId = await db.insert('routines', {
        'id': 1,
        'uuid': 'local-routine-uuid',
        'name': 'Offline Push Day',
        'created_at': 2000,
        'is_synced': 0,
      });
      final localExId = await db.insert('routine_exercises', {
        'id': 1,
        'uuid': 'local-ex-uuid',
        'routine_id': localRoutineId,
        'name': 'Bench Press',
        'order_index': 0,
        'is_synced': 0,
      });
      await db.insert('routine_sets', {
        'id': 1,
        'uuid': 'local-set-uuid',
        'routine_exercise_id': localExId,
        'set_number': 1,
        'weight_kg': 80.0,
        'reps': 8,
        'is_warmup': 0,
        'is_synced': 0,
      });

      await DatabaseHelper.clearAndPopulateCache(
        dbOverride: db,
        syncUnsyncedRoutines: () async {
          throw Exception('simulated upload failure');
        },
        fetchRemoteData: () async => remotePayload(
          routines: [
            {
              'id': 1,
              'uuid': 'remote-routine-uuid',
              'name': 'Remote Pull Day',
              'created_at': 1000,
            },
          ],
          routineExercises: [
            {
              'id': 1,
              'uuid': 'remote-ex-uuid',
              'routine_id': 1,
              'name': 'Barbell Row',
              'order_index': 0,
            },
          ],
          routineSets: [
            {
              'id': 1,
              'uuid': 'remote-set-uuid',
              'routine_exercise_id': 1,
              'set_number': 1,
              'weight_kg': 70.0,
              'reps': 10,
              'is_warmup': false,
            },
          ],
        ),
      );

      final routines = await db.query('routines', orderBy: 'created_at ASC');
      expect(routines.length, 2);
      expect(routines[0]['uuid'], 'remote-routine-uuid');
      expect(routines[0]['is_synced'], 1);
      expect(routines[1]['uuid'], 'local-routine-uuid');
      expect(routines[1]['name'], 'Offline Push Day');
      expect(routines[1]['is_synced'], 0);
      expect(routines[1]['id'], isNot(routines[0]['id']));

      final localExs = await db.query(
        'routine_exercises',
        where: 'routine_id = ?',
        whereArgs: [routines[1]['id']],
      );
      expect(localExs.length, 1);
      expect(localExs.first['name'], 'Bench Press');

      final localSets = await db.query(
        'routine_sets',
        where: 'routine_exercise_id = ?',
        whereArgs: [localExs.first['id']],
      );
      expect(localSets.length, 1);
      expect(localSets.first['weight_kg'], 80.0);
      expect(localSets.first['reps'], 8);
    },
  );

  test(
    'preserves offline edit of an existing remote routine with original ID and no duplicates',
    () async {
      final localRoutineId = await db.insert('routines', {
        'id': 10,
        'uuid': 'shared-uuid-10',
        'name': 'Updated Legs',
        'created_at': 1000,
        'is_synced': 0,
      });
      final localExId = await db.insert('routine_exercises', {
        'uuid': 'edited-ex-uuid',
        'routine_id': localRoutineId,
        'name': 'Front Squat',
        'order_index': 0,
        'is_synced': 0,
      });
      await db.insert('routine_sets', {
        'uuid': 'edited-set-uuid',
        'routine_exercise_id': localExId,
        'set_number': 1,
        'weight_kg': 100.0,
        'reps': 5,
        'is_warmup': 0,
        'is_synced': 0,
      });

      await DatabaseHelper.clearAndPopulateCache(
        dbOverride: db,
        syncUnsyncedRoutines: () async {
          throw Exception('simulated upload failure');
        },
        fetchRemoteData: () async => remotePayload(
          routines: [
            {
              'id': 10,
              'uuid': 'shared-uuid-10',
              'name': 'Old Legs',
              'created_at': 1000,
            },
            {
              'id': 20,
              'uuid': 'remote-uuid-20',
              'name': 'Upper Body',
              'created_at': 1500,
            },
          ],
          routineExercises: [
            {
              'id': 100,
              'uuid': 'old-remote-ex-uuid',
              'routine_id': 10,
              'name': 'Back Squat',
              'order_index': 0,
            },
            {
              'id': 200,
              'uuid': 'remote-ex-200',
              'routine_id': 20,
              'name': 'Overhead Press',
              'order_index': 0,
            },
          ],
          routineSets: [
            {
              'id': 1000,
              'uuid': 'old-remote-set-uuid',
              'routine_exercise_id': 100,
              'set_number': 1,
              'weight_kg': 90.0,
              'reps': 5,
              'is_warmup': false,
            },
            {
              'id': 2000,
              'uuid': 'remote-set-2000',
              'routine_exercise_id': 200,
              'set_number': 1,
              'weight_kg': 50.0,
              'reps': 8,
              'is_warmup': false,
            },
          ],
        ),
      );

      final routines = await db.query('routines', orderBy: 'created_at ASC');
      expect(routines.length, 2);

      final edited =
          routines.where((r) => r['uuid'] == 'shared-uuid-10').toList();
      expect(edited.length, 1);
      expect(edited.first['id'], 10);
      expect(edited.first['name'], 'Updated Legs');
      expect(edited.first['is_synced'], 0);

      final editedExs = await db.query(
        'routine_exercises',
        where: 'routine_id = ?',
        whereArgs: [edited.first['id']],
      );
      expect(editedExs.length, 1);
      expect(editedExs.first['name'], 'Front Squat');

      final editedSets = await db.query(
        'routine_sets',
        where: 'routine_exercise_id = ?',
        whereArgs: [editedExs.first['id']],
      );
      expect(editedSets.length, 1);
      expect(editedSets.first['weight_kg'], 100.0);

      final other =
          routines.where((r) => r['uuid'] == 'remote-uuid-20').toList();
      expect(other.length, 1);
      expect(other.first['name'], 'Upper Body');
      expect(other.first['is_synced'], 1);
    },
  );

  test(
    'deleteRoutine targets Supabase by uuid instead of local SQLite id',
    () async {
      final localId = await db.insert('routines', {
        'id': 21,
        'uuid': 'local-routine-uuid',
        'name': 'Offline Routine',
        'created_at': 2000,
        'is_synced': 0,
      });

      final remoteDeleteCalls = <(String, Object)>[];
      await RoutineDao().deleteRoutine(
        localId,
        dbOverride: db,
        deleteRemoteWhere: (column, value) async {
          remoteDeleteCalls.add((column, value));
        },
      );

      expect(remoteDeleteCalls, [('uuid', 'local-routine-uuid')]);
      final remaining = await db.query('routines');
      expect(remaining, isEmpty);
    },
  );

  test(
    'preserves reordered routine exercise order_index without duplicates on sync',
    () async {
      await DatabaseHelper.clearAndPopulateCache(
        dbOverride: db,
        syncUnsyncedRoutines: () async {},
        fetchRemoteData: () async => remotePayload(
          routines: [
            {
              'id': 30,
              'uuid': 'reordered-routine-uuid',
              'name': 'Push Day',
              'created_at': 3000,
            },
          ],
          routineExercises: [
            {
              'id': 301,
              'uuid': 'ex-301',
              'routine_id': 30,
              'name': 'Tricep Pushdown',
              'order_index': 2,
            },
            {
              'id': 302,
              'uuid': 'ex-302',
              'routine_id': 30,
              'name': 'Incline Dumbbell Press',
              'order_index': 0,
            },
            {
              'id': 303,
              'uuid': 'ex-303',
              'routine_id': 30,
              'name': 'Lateral Raise',
              'order_index': 1,
            },
          ],
          routineSets: [],
        ),
      );

      final ordered = await db.query(
        'routine_exercises',
        where: 'routine_id = ?',
        whereArgs: [30],
        orderBy: 'order_index ASC',
      );
      expect(
        ordered.map((e) => e['name']).toList(),
        ['Incline Dumbbell Press', 'Lateral Raise', 'Tricep Pushdown'],
      );
      expect(RoutineDao.isMutatingRoutine, isFalse);
    },
  );

  test(
    'clearAllLocalData wipes all local SQLite tables cleanly',
    () async {
      final sessionId = await db.insert('sessions', {
        'date': '2026-11-30',
        'name': 'User A Session',
        'created_at': 1000,
      });
      final exId = await db.insert('exercises', {
        'session_id': sessionId,
        'name': 'Bench Press',
        'order_index': 0,
      });
      await db.insert('sets', {
        'exercise_id': exId,
        'set_number': 1,
        'weight_kg': 60.0,
        'reps': 10,
        'created_at': 1001,
      });
      final routineId = await db.insert('routines', {
        'uuid': 'user-a-routine',
        'name': 'User A Push',
        'created_at': 1000,
        'is_synced': 0,
      });
      final routineExId = await db.insert('routine_exercises', {
        'uuid': 'user-a-rex',
        'routine_id': routineId,
        'name': 'Bench Press',
        'order_index': 0,
        'is_synced': 0,
      });
      await db.insert('routine_sets', {
        'uuid': 'user-a-rset',
        'routine_exercise_id': routineExId,
        'set_number': 1,
        'weight_kg': 60.0,
        'reps': 8,
        'is_synced': 0,
      });
      await db.insert('ai_chat_messages', {
        'uuid': 'msg-1',
        'is_user': 1,
        'text': 'Private chat from User A',
        'timestamp': 1002,
      });
      await db.insert('custom_exercises', {
        'uuid': 'cex-1',
        'name': 'User A Secret Lift',
        'category': 'chest',
        'created_at': 1003,
      });
      await db.insert('profiles', {
        'id': 'user-a',
        'height': 175.0,
        'updated_at': 1004,
      });
      await db.insert('weight_logs', {
        'uuid': 'wl-1',
        'weight_kg': 70.0,
        'logged_at': 1005,
      });
      await db.insert('exercise_configs', {
        'name': 'Bench Press',
        'rep_min': 6,
        'rep_max': 10,
      });

      await DatabaseHelper.clearAllLocalData(dbOverride: db);

      for (final table in [
        'sets',
        'exercises',
        'sessions',
        'exercise_configs',
        'profiles',
        'weight_logs',
        'routine_sets',
        'routine_exercises',
        'routines',
        'ai_chat_messages',
        'custom_exercises',
      ]) {
        expect(await db.query(table), isEmpty, reason: 'Table $table should be empty');
      }
    },
  );

  test(
    'clearLocalDataIfUserChanged wipes cache on account switch and preserves for same user',
    () async {
      await db.insert('routines', {
        'uuid': 'r-user-a',
        'name': 'User A Routine',
        'created_at': 1000,
        'is_synced': 0,
      });
      await db.insert('ai_chat_messages', {
        'uuid': 'chat-user-a',
        'is_user': 1,
        'text': 'Hello from User A',
        'timestamp': 1001,
      });

      String? savedUserId;
      final sameUserSwitched = await DatabaseHelper.clearLocalDataIfUserChanged(
        'user-a',
        dbOverride: db,
        previousUserIdOverride: 'user-a',
        saveUserIdOverride: (id) async => savedUserId = id,
      );
      expect(sameUserSwitched, isFalse);
      expect(savedUserId, 'user-a');
      expect((await db.query('routines')).length, 1);
      expect((await db.query('ai_chat_messages')).length, 1);

      final differentUserSwitched =
          await DatabaseHelper.clearLocalDataIfUserChanged(
        'user-b',
        dbOverride: db,
        previousUserIdOverride: 'user-a',
        saveUserIdOverride: (id) async => savedUserId = id,
      );
      expect(differentUserSwitched, isTrue);
      expect(savedUserId, 'user-b');
      expect(await db.query('routines'), isEmpty);
      expect(await db.query('ai_chat_messages'), isEmpty);
    },
  );

  test(
    'clears synced local routines when remote returns empty list (last routine deleted)',
    () async {
      await db.insert('routines', {
        'id': 50,
        'uuid': 'deleted-remote-uuid',
        'name': 'Last Remote Routine',
        'created_at': 1000,
        'is_synced': 1,
      });

      await DatabaseHelper.clearAndPopulateCache(
        dbOverride: db,
        syncUnsyncedRoutines: () async {},
        fetchRemoteData: () async => remotePayload(
          routines: [],
          routineExercises: [],
          routineSets: [],
        ),
      );

      expect(await db.query('routines'), isEmpty);
    },
  );

  test(
    'deleteRoutine rethrows on remote failure for synced routine without deleting locally',
    () async {
      final id = await db.insert('routines', {
        'id': 60,
        'uuid': 'synced-routine-uuid',
        'name': 'Synced Routine',
        'created_at': 1000,
        'is_synced': 1,
      });

      await expectLater(
        RoutineDao().deleteRoutine(
          id,
          dbOverride: db,
          deleteRemoteWhere: (_, __) async => throw Exception('offline'),
        ),
        throwsException,
      );

      final remaining = await db.query('routines');
      expect(remaining.length, 1);
      expect(remaining.first['uuid'], 'synced-routine-uuid');
    },
  );
}
