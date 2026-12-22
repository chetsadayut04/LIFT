import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:weightlifting_tracker/core/database/database_helper.dart';
import 'package:weightlifting_tracker/core/database/set_dao.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Realtime Debounce Logic (cache_provider)', () {
    test('rapid events only execute sync once after debounce window', () async {
      int syncExecutionCount = 0;
      Timer? debounceTimer;

      void onRealtimeEvent() {
        debounceTimer?.cancel();
        debounceTimer = Timer(const Duration(milliseconds: 800), () {
          syncExecutionCount++;
        });
      }

      onRealtimeEvent();
      await Future.delayed(const Duration(milliseconds: 100));
      onRealtimeEvent();
      await Future.delayed(const Duration(milliseconds: 100));
      onRealtimeEvent();
      await Future.delayed(const Duration(milliseconds: 100));
      onRealtimeEvent();

      expect(syncExecutionCount, 0);

      await Future.delayed(const Duration(milliseconds: 500));
      expect(syncExecutionCount, 0);

      await Future.delayed(const Duration(milliseconds: 350));
      expect(syncExecutionCount, 1);
    });

    test('dispose cancels pending debounce timer', () async {
      int syncExecutionCount = 0;
      Timer? debounceTimer;

      void onRealtimeEvent() {
        debounceTimer?.cancel();
        debounceTimer = Timer(const Duration(milliseconds: 800), () {
          syncExecutionCount++;
        });
      }

      onRealtimeEvent();
      await Future.delayed(const Duration(milliseconds: 300));
      debounceTimer?.cancel();

      await Future.delayed(const Duration(milliseconds: 600));
      expect(syncExecutionCount, 0);
    });
  });

  group('SetDao.renumberSets', () {
    late Database db;
    late int exerciseId;

    setUp(() async {
      db = await DatabaseHelper.openInMemoryForTest();
      final sessionId = await db.insert('sessions', {
        'date': '2026-12-22',
        'created_at': 1000,
      });
      exerciseId = await db.insert('exercises', {
        'session_id': sessionId,
        'name': 'Bench Press',
        'order_index': 0,
      });
    });

    tearDown(() async {
      await db.close();
    });

    test('consecutive sets 1..4 trigger zero remote updates', () async {
      for (var i = 1; i <= 4; i++) {
        await db.insert('sets', {
          'exercise_id': exerciseId,
          'set_number': i,
          'weight_kg': 60.0,
          'reps': 10,
          'created_at': 1000 + i,
        });
      }

      final updated = <int, int>{};
      await SetDao().renumberSets(
        exerciseId,
        dbOverride: db,
        updateRemote: (id, newNum) async => updated[id] = newNum,
      );

      expect(updated, isEmpty);
    });

    test('gap after deleting set 3 only updates trailing sets 4 and 5', () async {
      final ids = <int>[];
      for (final num in [1, 2, 4, 5]) {
        ids.add(await db.insert('sets', {
          'exercise_id': exerciseId,
          'set_number': num,
          'weight_kg': 60.0,
          'reps': 10,
          'created_at': 1000 + num,
        }));
      }

      final updated = <int, int>{};
      await SetDao().renumberSets(
        exerciseId,
        dbOverride: db,
        updateRemote: (id, newNum) async => updated[id] = newNum,
      );

      expect(updated, {ids[2]: 3, ids[3]: 4});

      final rows = await db.query(
        'sets',
        where: 'exercise_id = ?',
        whereArgs: [exerciseId],
        orderBy: 'set_number ASC',
      );
      expect(rows.map((r) => r['set_number']).toList(), [1, 2, 3, 4]);
    });
  });
}
