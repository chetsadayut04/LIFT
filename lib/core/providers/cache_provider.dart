import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/ai_coach/ai_chat_provider.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/home/home_provider.dart';
import '../../features/history/history_provider.dart';
import '../../features/stats/stats_provider.dart';
import '../../features/workout/active_workout_provider.dart';
import '../../features/workout/routine_provider.dart';
import '../database/database_helper.dart';
import '../database/routine_dao.dart';

final cacheInitProvider = FutureProvider<void>((ref) async {
  final userId = ref.watch(authProvider.select((user) => user?.id));
  if (userId == null) return;

  var isDisposed = false;

  Future<void> syncFromCloud() async {
    try {
      await DatabaseHelper.clearAndPopulateCache();
      if (isDisposed) return;
      ref.invalidate(homeProvider);
      ref.invalidate(historyProvider);
      ref.invalidate(statsProvider);
      ref.invalidate(routineProvider);
      ref.invalidate(aiChatProvider);
      ref.read(activeWorkoutProvider.notifier).loadTodaySession();
    } catch (e) {
      if (kDebugMode) {
        print("Failed to populate cache from Supabase: $e");
      }
    }
  }

  // 1. Cache-first startup: render immediately if local cache belongs to userId
  final prefs = await SharedPreferences.getInstance();
  final hasWarmCache =
      prefs.getString(DatabaseHelper.lastCachedUserIdKey) == userId;

  await DatabaseHelper.clearLocalDataIfUserChanged(userId);
  if (hasWarmCache) {
    unawaited(syncFromCloud());
  } else {
    await syncFromCloud();
  }

  // 2. Set up Supabase Realtime listener to sync live updates between devices
  final supabase = Supabase.instance.client;
  final channel = supabase.channel('db-changes');
  Timer? debounceTimer;

  void scheduleSync() {
    debounceTimer?.cancel();
    debounceTimer = Timer(const Duration(milliseconds: 800), () async {
      // Defer cache wipe/pull while a routine save/update is actively writing
      if (RoutineDao.isMutatingRoutine) {
        scheduleSync();
        return;
      }
      try {
        await DatabaseHelper.clearAndPopulateCache();
        ref.invalidate(homeProvider);
        ref.invalidate(historyProvider);
        ref.invalidate(statsProvider);
        ref.invalidate(routineProvider);
        ref.read(activeWorkoutProvider.notifier).loadTodaySession();
      } catch (e) {
        if (kDebugMode) {
          print("Error updating cache on realtime change: $e");
        }
      }
    });
  }

  const userTables = [
    'sessions',
    'exercises',
    'sets',
    'exercise_configs',
    'weight_logs',
    'routines',
    'routine_exercises',
    'routine_sets',
  ];

  for (final table in userTables) {
    channel.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: table,
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'user_id',
        value: userId,
      ),
      callback: (_) => scheduleSync(),
    );
  }

  channel
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'profiles',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'id',
          value: userId,
        ),
        callback: (_) => scheduleSync(),
      )
      .subscribe();

  // Cancel subscription when user logs out or provider is disposed
  ref.onDispose(() {
    isDisposed = true;
    debounceTimer?.cancel();
    supabase.removeChannel(channel);
  });
});