import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'routine_dao.dart';

String generateUUID() {
  final random = Random.secure();
  final values = List<int>.generate(16, (i) => random.nextInt(256));
  values[6] = (values[6] & 0x0f) | 0x40; // version 4
  values[8] = (values[8] & 0x3f) | 0x80; // variant RFC 4122
  final buffer = StringBuffer();
  for (var i = 0; i < 16; i++) {
    if (i == 4 || i == 6 || i == 8 || i == 10) {
      buffer.write('-');
    }
    buffer.write(values[i].toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

class DatabaseHelper {
  static Database? _db;
  static const String lastCachedUserIdKey = 'last_cached_user_id';

  static Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  static Future<String> _dbPath() async {
    if (kIsWeb) {
      return 'weightlifting.db';
    }
    if (Platform.isWindows) {
      final appData =
          Platform.environment['APPDATA'] ??
          Platform.environment['USERPROFILE'] ??
          '.';
      final dir = Directory(join(appData, 'weightlifting_tracker'));
      await dir.create(recursive: true);
      return join(dir.path, 'weightlifting.db');
    }
    if (Platform.isLinux) {
      final home = Platform.environment['HOME'] ?? '.';
      final dir = Directory(
        join(home, '.local', 'share', 'weightlifting_tracker'),
      );
      await dir.create(recursive: true);
      return join(dir.path, 'weightlifting.db');
    }
    return join(await getDatabasesPath(), 'weightlifting.db');
  }

  @visibleForTesting
  static Future<Database> openInMemoryForTest() =>
      _open(pathOverride: inMemoryDatabasePath);

  static Future<Database> _open({String? pathOverride}) async {
    return openDatabase(
      pathOverride ?? await _dbPath(),
      version: 10,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE sessions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT,
            is_synced INTEGER DEFAULT 0,
            date TEXT NOT NULL,
            name TEXT,
            created_at INTEGER NOT NULL,
            finished_at INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE exercises (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT,
            is_synced INTEGER DEFAULT 0,
            session_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            order_index INTEGER NOT NULL,
            FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE sets (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT,
            is_synced INTEGER DEFAULT 0,
            exercise_id INTEGER NOT NULL,
            set_number INTEGER NOT NULL,
            weight_kg REAL NOT NULL,
            reps INTEGER NOT NULL,
            created_at INTEGER NOT NULL,
            is_warmup INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (exercise_id) REFERENCES exercises(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE exercise_configs (
            name TEXT PRIMARY KEY,
            rep_min INTEGER NOT NULL DEFAULT 8,
            rep_max INTEGER NOT NULL DEFAULT 12,
            is_synced INTEGER DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE profiles (
            id TEXT PRIMARY KEY,
            height REAL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE weight_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT UNIQUE,
            weight_kg REAL NOT NULL,
            logged_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE routines (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT UNIQUE,
            name TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            is_synced INTEGER DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE routine_exercises (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT UNIQUE,
            routine_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            order_index INTEGER NOT NULL,
            is_synced INTEGER DEFAULT 0,
            FOREIGN KEY (routine_id) REFERENCES routines(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE routine_sets (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT UNIQUE,
            routine_exercise_id INTEGER NOT NULL,
            set_number INTEGER NOT NULL,
            weight_kg REAL NOT NULL DEFAULT 0.0,
            reps INTEGER NOT NULL DEFAULT 10,
            is_warmup INTEGER NOT NULL DEFAULT 0,
            is_synced INTEGER DEFAULT 0,
            FOREIGN KEY (routine_exercise_id) REFERENCES routine_exercises(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE ai_chat_messages (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT UNIQUE,
            is_user INTEGER NOT NULL,
            text TEXT NOT NULL,
            timestamp INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE custom_exercises (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT UNIQUE,
            name TEXT UNIQUE NOT NULL,
            category TEXT,
            created_at INTEGER NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE sessions ADD COLUMN name TEXT');
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE sets ADD COLUMN is_warmup INTEGER NOT NULL DEFAULT 0',
          );
        }
        if (oldVersion < 4) {
          await db.execute(
            'ALTER TABLE sessions ADD COLUMN finished_at INTEGER',
          );
        }
        if (oldVersion < 5) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS exercise_configs (
              name TEXT PRIMARY KEY,
              rep_min INTEGER NOT NULL DEFAULT 8,
              rep_max INTEGER NOT NULL DEFAULT 12
            )
          ''');
        }
        if (oldVersion < 6) {
          try {
            await db.execute(
              'ALTER TABLE sessions ADD COLUMN finished_at INTEGER',
            );
          } catch (_) {
            // Ignore if column already exists
          }
        }
        if (oldVersion < 7) {
          await db.execute('ALTER TABLE sessions ADD COLUMN uuid TEXT');
          await db.execute(
            'ALTER TABLE sessions ADD COLUMN is_synced INTEGER DEFAULT 0',
          );
          await db.execute('ALTER TABLE exercises ADD COLUMN uuid TEXT');
          await db.execute(
            'ALTER TABLE exercises ADD COLUMN is_synced INTEGER DEFAULT 0',
          );
          await db.execute('ALTER TABLE sets ADD COLUMN uuid TEXT');
          await db.execute(
            'ALTER TABLE sets ADD COLUMN is_synced INTEGER DEFAULT 0',
          );
          await db.execute(
            'ALTER TABLE exercise_configs ADD COLUMN is_synced INTEGER DEFAULT 0',
          );
          await db.execute('''
            CREATE TABLE IF NOT EXISTS tombstones (
              uuid TEXT PRIMARY KEY,
              table_name TEXT NOT NULL,
              deleted_at INTEGER NOT NULL
            )
          ''');
          await _backfillUUIDs(db);
        }
        if (oldVersion < 8) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS profiles (
              id TEXT PRIMARY KEY,
              height REAL,
              updated_at INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS weight_logs (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              uuid TEXT UNIQUE,
              weight_kg REAL NOT NULL,
              logged_at INTEGER NOT NULL
            )
          ''');
        }
        if (oldVersion < 9) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS routines (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              uuid TEXT UNIQUE,
              name TEXT NOT NULL,
              created_at INTEGER NOT NULL,
              is_synced INTEGER DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS routine_exercises (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              uuid TEXT UNIQUE,
              routine_id INTEGER NOT NULL,
              name TEXT NOT NULL,
              order_index INTEGER NOT NULL,
              is_synced INTEGER DEFAULT 0,
              FOREIGN KEY (routine_id) REFERENCES routines(id) ON DELETE CASCADE
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS routine_sets (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              uuid TEXT UNIQUE,
              routine_exercise_id INTEGER NOT NULL,
              set_number INTEGER NOT NULL,
              weight_kg REAL NOT NULL DEFAULT 0.0,
              reps INTEGER NOT NULL DEFAULT 10,
              is_warmup INTEGER NOT NULL DEFAULT 0,
              is_synced INTEGER DEFAULT 0,
              FOREIGN KEY (routine_exercise_id) REFERENCES routine_exercises(id) ON DELETE CASCADE
            )
          ''');
        }
        if (oldVersion < 10) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS ai_chat_messages (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              uuid TEXT UNIQUE,
              is_user INTEGER NOT NULL,
              text TEXT NOT NULL,
              timestamp INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS custom_exercises (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              uuid TEXT UNIQUE,
              name TEXT UNIQUE NOT NULL,
              category TEXT,
              created_at INTEGER NOT NULL
            )
          ''');
        }
      },
    );
  }

  static Future<void> _backfillUUIDs(Database db) async {
    final sessions = await db.query(
      'sessions',
      columns: ['id'],
      where: 'uuid IS NULL',
    );
    for (final row in sessions) {
      final id = row['id'] as int;
      await db.update(
        'sessions',
        {'uuid': generateUUID()},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    final exercises = await db.query(
      'exercises',
      columns: ['id'],
      where: 'uuid IS NULL',
    );
    for (final row in exercises) {
      final id = row['id'] as int;
      await db.update(
        'exercises',
        {'uuid': generateUUID()},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    final sets = await db.query('sets', columns: ['id'], where: 'uuid IS NULL');
    for (final row in sets) {
      final id = row['id'] as int;
      await db.update(
        'sets',
        {'uuid': generateUUID()},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  static Future<void>? _cacheSyncInFlight;

  /// Wipes all locally cached SQLite tables (used on sign-out or account switch).
  static Future<void> clearAllLocalData({
    @visibleForTesting Database? dbOverride,
  }) async {
    if (dbOverride == null && _cacheSyncInFlight != null) {
      try {
        await _cacheSyncInFlight;
      } catch (_) {}
    }
    final db = dbOverride ?? await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      batch.delete('sets');
      batch.delete('exercises');
      batch.delete('sessions');
      batch.delete('exercise_configs');
      batch.delete('profiles');
      batch.delete('weight_logs');
      batch.delete('routine_sets');
      batch.delete('routine_exercises');
      batch.delete('routines');
      batch.delete('ai_chat_messages');
      batch.delete('custom_exercises');
      await batch.commit(noResult: true);
    });
  }

  /// Ensures local SQLite cache belongs to [currentUserId]. If a different
  /// account was previously cached on this device, wipes all local tables
  /// before any sync runs so data never leaks across accounts.
  static Future<bool> clearLocalDataIfUserChanged(
    String currentUserId, {
    @visibleForTesting Database? dbOverride,
    @visibleForTesting String? previousUserIdOverride,
    @visibleForTesting Future<void> Function(String userId)? saveUserIdOverride,
  }) async {
    SharedPreferences? prefs;
    final previousUserId = previousUserIdOverride ??
        (prefs = await SharedPreferences.getInstance())
            .getString(lastCachedUserIdKey);

    final switched =
        previousUserId != null && previousUserId != currentUserId;
    if (switched) {
      await clearAllLocalData(dbOverride: dbOverride);
    }

    if (saveUserIdOverride != null) {
      await saveUserIdOverride(currentUserId);
    } else {
      prefs ??= await SharedPreferences.getInstance();
      await prefs.setString(lastCachedUserIdKey, currentUserId);
    }

    return switched;
  }

  static Future<void> clearAndPopulateCache({
    @visibleForTesting Database? dbOverride,
    @visibleForTesting Future<void> Function()? syncUnsyncedRoutines,
    @visibleForTesting Future<List<dynamic>> Function()? fetchRemoteData,
  }) {
    if (dbOverride == null && _cacheSyncInFlight != null) {
      return _cacheSyncInFlight!;
    }
    final future = _clearAndPopulateCacheImpl(
      dbOverride: dbOverride,
      syncUnsyncedRoutines: syncUnsyncedRoutines,
      fetchRemoteData: fetchRemoteData,
    );
    if (dbOverride == null) {
      _cacheSyncInFlight = future;
      future.whenComplete(() {
        if (identical(_cacheSyncInFlight, future)) {
          _cacheSyncInFlight = null;
        }
      });
    }
    return future;
  }

  static Future<void> _clearAndPopulateCacheImpl({
    Database? dbOverride,
    Future<void> Function()? syncUnsyncedRoutines,
    Future<List<dynamic>> Function()? fetchRemoteData,
  }) async {
    final useOverrides =
        dbOverride != null || syncUnsyncedRoutines != null || fetchRemoteData != null;
    final supabase = useOverrides ? null : Supabase.instance.client;
    final user = supabase?.auth.currentUser;
    if (!useOverrides && user == null) return;

    // 0. Push any unsynced local routines up to Supabase before refreshing cache
    try {
      await (syncUnsyncedRoutines ?? RoutineDao().syncUnsyncedRoutines)();
    } catch (_) {}

    Future<List<dynamic>?> safeSelect(Future<List<dynamic>> query) async {
      try {
        return await query;
      } catch (_) {
        return null;
      }
    }

    // 1. Fetch all remote data from Supabase in parallel
    final results = await (fetchRemoteData ??
        () => Future.wait<dynamic>([
              supabase!.from('sessions').select().eq('user_id', user!.id),
              supabase.from('exercises').select().eq('user_id', user.id),
              supabase.from('sets').select().eq('user_id', user.id),
              supabase.from('exercise_configs').select().eq('user_id', user.id),
              supabase.from('profiles').select().eq('id', user.id).maybeSingle(),
              supabase.from('weight_logs').select().eq('user_id', user.id),
              safeSelect(supabase.from('routines').select().eq('user_id', user.id)),
              safeSelect(supabase.from('routine_exercises').select().eq('user_id', user.id)),
              safeSelect(supabase.from('routine_sets').select().eq('user_id', user.id)),
              safeSelect(supabase.from('ai_chat_messages').select().eq('user_id', user.id)),
              safeSelect(supabase.from('custom_exercises').select().eq('user_id', user.id)),
            ]))();

    final remoteSessions = results[0] as List;
    final remoteExercises = results[1] as List;
    final remoteSets = results[2] as List;
    final remoteConfigs = results[3] as List;
    final remoteProfile = results[4] as Map<String, dynamic>?;
    final remoteWeightLogs = results[5] as List;
    final remoteRoutines = results[6] as List?;
    final remoteRoutineExercises = results[7] as List?;
    final remoteRoutineSets = results[8] as List?;
    final remoteAiMessages = results.length > 9 ? results[9] as List? : null;
    final remoteCustomExercises = results.length > 10 ? results[10] as List? : null;
    final routinesFetched =
        remoteRoutines != null &&
        remoteRoutineExercises != null &&
        remoteRoutineSets != null;

    // 2. Clear and batch insert into local SQLite in a single transaction
    final db = dbOverride ?? await database;
    await db.transaction((txn) async {
      // Snapshot any unsynced local routines (is_synced = 0) before clearing
      final preservedRoutines = <Map<String, dynamic>>[];
      final unsyncedUuids = <String>{};
      final unsyncedNullUuidIds = <int>{};
      if (routinesFetched) {
        final unsyncedRows = await txn.query(
          'routines',
          where: 'is_synced = 0',
          orderBy: 'created_at ASC',
        );
        for (final r in unsyncedRows) {
          final localId = r['id'] as int;
          final uuid = r['uuid'] as String?;
          if (uuid != null) {
            unsyncedUuids.add(uuid);
          } else {
            unsyncedNullUuidIds.add(localId);
          }
          final exRows = await txn.query(
            'routine_exercises',
            where: 'routine_id = ?',
            whereArgs: [localId],
            orderBy: 'order_index ASC',
          );
          final exercises = <Map<String, dynamic>>[];
          for (final ex in exRows) {
            final setRows = await txn.query(
              'routine_sets',
              where: 'routine_exercise_id = ?',
              whereArgs: [ex['id']],
              orderBy: 'set_number ASC',
            );
            exercises.add({'row': ex, 'sets': setRows});
          }
          preservedRoutines.add({'row': r, 'exercises': exercises});
        }
      }

      final batch = txn.batch();

      // Clear existing local tables
      batch.delete('sets');
      batch.delete('exercises');
      batch.delete('sessions');
      batch.delete('exercise_configs');
      batch.delete('profiles');
      batch.delete('weight_logs');

      // Batch insert into local SQLite
      for (final s in remoteSessions) {
        batch.insert('sessions', {
          'id': s['id'] as int,
          'date': s['date'] as String,
          'name': s['name'] as String?,
          'created_at': s['created_at'] as int,
          'finished_at': s['finished_at'] as int?,
        });
      }

      for (final ex in remoteExercises) {
        batch.insert('exercises', {
          'id': ex['id'] as int,
          'session_id': ex['session_id'] as int,
          'name': ex['name'] as String,
          'order_index': ex['order_index'] as int,
        });
      }

      for (final s in remoteSets) {
        batch.insert('sets', {
          'id': s['id'] as int,
          'exercise_id': s['exercise_id'] as int,
          'set_number': s['set_number'] as int,
          'weight_kg': (s['weight_kg'] as num).toDouble(),
          'reps': s['reps'] as int,
          'created_at': s['created_at'] as int,
          'is_warmup': (s['is_warmup'] as bool) ? 1 : 0,
        });
      }

      for (final cfg in remoteConfigs) {
        batch.insert('exercise_configs', {
          'name': cfg['name'] as String,
          'rep_min': cfg['rep_min'] as int,
          'rep_max': cfg['rep_max'] as int,
        });
      }

      if (remoteProfile != null) {
        batch.insert('profiles', {
          'id': remoteProfile['id'] as String,
          'height': (remoteProfile['height'] as num?)?.toDouble(),
          'updated_at': remoteProfile['updated_at'] as int,
        });
      }

      for (final wl in remoteWeightLogs) {
        batch.insert('weight_logs', {
          'id': wl['id'] as int,
          'uuid': wl['uuid'] as String,
          'weight_kg': (wl['weight_kg'] as num).toDouble(),
          'logged_at': wl['logged_at'] as int,
        });
      }

      final insertedRemoteRoutineIds = <int>{};

      if (routinesFetched) {
        batch.delete('routine_sets');
        batch.delete('routine_exercises');
        batch.delete('routines');

        final insertedRemoteExerciseIds = <int>{};

        for (final r in remoteRoutines) {
          final remoteId = r['id'] as int;
          final remoteUuid = r['uuid'] as String?;
          final overriddenLocally = remoteUuid != null
              ? unsyncedUuids.contains(remoteUuid)
              : unsyncedNullUuidIds.contains(remoteId);
          if (overriddenLocally) continue;

          insertedRemoteRoutineIds.add(remoteId);
          batch.insert('routines', {
            'id': remoteId,
            'uuid': remoteUuid,
            'name': r['name'] as String,
            'created_at': r['created_at'] as int,
            'is_synced': 1,
          });
        }
        for (final re in remoteRoutineExercises) {
          final routineId = re['routine_id'] as int;
          if (!insertedRemoteRoutineIds.contains(routineId)) continue;
          final remoteExId = re['id'] as int;
          insertedRemoteExerciseIds.add(remoteExId);
          batch.insert('routine_exercises', {
            'id': remoteExId,
            'uuid': re['uuid'] as String?,
            'routine_id': routineId,
            'name': re['name'] as String,
            'order_index': re['order_index'] as int,
            'is_synced': 1,
          });
        }
        for (final rs in remoteRoutineSets) {
          final exId = rs['routine_exercise_id'] as int;
          if (!insertedRemoteExerciseIds.contains(exId)) continue;
          batch.insert('routine_sets', {
            'id': rs['id'] as int,
            'uuid': rs['uuid'] as String?,
            'routine_exercise_id': exId,
            'set_number': rs['set_number'] as int,
            'weight_kg': (rs['weight_kg'] as num).toDouble(),
            'reps': rs['reps'] as int,
            'is_warmup': (rs['is_warmup'] as bool? ?? false) ? 1 : 0,
            'is_synced': 1,
          });
        }
      }

      if (remoteAiMessages != null) {
        batch.delete('ai_chat_messages');
        for (final m in remoteAiMessages) {
          batch.insert('ai_chat_messages', {
            'id': m['id'] as int,
            'uuid': m['uuid'] as String,
            'is_user': (m['is_user'] as bool) ? 1 : 0,
            'text': m['text'] as String,
            'timestamp': m['timestamp'] as int,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      if (remoteCustomExercises != null) {
        batch.delete('custom_exercises');
        for (final ce in remoteCustomExercises) {
          batch.insert('custom_exercises', {
            'id': ce['id'] as int,
            'uuid': ce['uuid'] as String,
            'name': ce['name'] as String,
            'category': ce['category'] as String?,
            'created_at': ce['created_at'] as int,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      await batch.commit(noResult: true);

      // Re-insert preserved unsynced routines, keeping original ID when non-colliding
      for (final entry in preservedRoutines) {
        final r = entry['row'] as Map<String, dynamic>;
        final originalId = r['id'] as int;
        final newRoutineId = await txn.insert('routines', {
          if (!insertedRemoteRoutineIds.contains(originalId)) 'id': originalId,
          'uuid': r['uuid'],
          'name': r['name'],
          'created_at': r['created_at'],
          'is_synced': 0,
        });
        final exercises = entry['exercises'] as List<Map<String, dynamic>>;
        for (final exEntry in exercises) {
          final ex = exEntry['row'] as Map<String, dynamic>;
          final newExId = await txn.insert('routine_exercises', {
            'uuid': ex['uuid'],
            'routine_id': newRoutineId,
            'name': ex['name'],
            'order_index': ex['order_index'],
            'is_synced': 0,
          });
          final sets = exEntry['sets'] as List<Map<String, dynamic>>;
          for (final s in sets) {
            await txn.insert('routine_sets', {
              'uuid': s['uuid'],
              'routine_exercise_id': newExId,
              'set_number': s['set_number'],
              'weight_kg': s['weight_kg'],
              'reps': s['reps'],
              'is_warmup': s['is_warmup'],
              'is_synced': 0,
            });
          }
        }
      }
    });
  }
}
