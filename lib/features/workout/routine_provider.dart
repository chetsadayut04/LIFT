import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/routine_dao.dart';
import '../../core/models/routine.dart';
import '../../core/models/routine_exercise.dart';
import '../../core/models/routine_set.dart';

class RoutineExerciseWithSets {
  final RoutineExercise exercise;
  final List<RoutineSet> sets;

  RoutineExerciseWithSets({required this.exercise, required this.sets});
}

class RoutineWithDetails {
  final Routine routine;
  final List<RoutineExerciseWithSets> exercises;

  RoutineWithDetails({required this.routine, required this.exercises});
}

class RoutineState {
  final List<RoutineWithDetails> routines;
  final bool isLoading;
  final String? error;

  const RoutineState({
    this.routines = const [],
    this.isLoading = false,
    this.error,
  });

  RoutineState copyWith({
    List<RoutineWithDetails>? routines,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) => RoutineState(
        routines: routines ?? this.routines,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
      );
}

class RoutineNotifier extends StateNotifier<RoutineState> {
  final _dao = RoutineDao();

  RoutineNotifier() : super(const RoutineState()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final results = await Future.wait([
        _dao.getRoutines(),
        _dao.getAllExercises(),
        _dao.getAllSets(),
      ]);
      final list = results[0] as List<Routine>;
      final allExercises = results[1] as List<RoutineExercise>;
      final allSets = results[2] as List<RoutineSet>;

      final setsByExId = <int, List<RoutineSet>>{};
      for (final s in allSets) {
        setsByExId.putIfAbsent(s.routineExerciseId, () => []).add(s);
      }

      final exsByRoutineId = <int, List<RoutineExerciseWithSets>>{};
      for (final ex in allExercises) {
        exsByRoutineId
            .putIfAbsent(ex.routineId, () => [])
            .add(RoutineExerciseWithSets(
              exercise: ex,
              sets: setsByExId[ex.id] ?? const [],
            ));
      }

      final detailsList = list
          .map((r) => RoutineWithDetails(
                routine: r,
                exercises: exsByRoutineId[r.id] ?? const [],
              ))
          .toList();

      state = state.copyWith(
        routines: detailsList,
        isLoading: false,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> addRoutine(String name, List<Map<String, dynamic>> exercises) async {
    await _dao.saveFullRoutine(name: name, exercises: exercises);
    await load();
  }

  Future<void> updateRoutine(int routineId, String name, List<Map<String, dynamic>> exercises) async {
    await _dao.updateFullRoutine(routineId: routineId, name: name, exercises: exercises);
    await load();
  }

  Future<void> deleteRoutine(int id) async {
    await _dao.deleteRoutine(id);
    await load();
  }
}

final routineProvider = StateNotifierProvider<RoutineNotifier, RoutineState>(
  (_) => RoutineNotifier(),
);
