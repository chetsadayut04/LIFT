import 'package:flutter_test/flutter_test.dart';
import 'package:weightlifting_tracker/core/constants/preset_exercises.dart';
import 'package:weightlifting_tracker/core/utils/exercise_search_helper.dart';

void main() {
  group('classifyExerciseCategory', () {
    test('classifies preset and custom exercise names into muscle groups', () {
      expect(classifyExerciseCategory('Bench Press'), ExerciseCategory.chest);
      expect(classifyExerciseCategory('Pec Dec'), ExerciseCategory.chest);
      expect(classifyExerciseCategory('Lat Pulldown'), ExerciseCategory.back);
      expect(
        classifyExerciseCategory('One Arm Single Row'),
        ExerciseCategory.back,
      );
      expect(
        classifyExerciseCategory('Romanian Deadlift'),
        ExerciseCategory.legs,
      );
      expect(
        classifyExerciseCategory('Seated Leg Curl'),
        ExerciseCategory.legs,
      );
      expect(
        classifyExerciseCategory('Dumbbell Lateral Raises'),
        ExerciseCategory.shoulders,
      );
      expect(
        classifyExerciseCategory('Overhead Tricep Extension'),
        ExerciseCategory.arms,
      );
      expect(
        classifyExerciseCategory('Cable Crunch'),
        ExerciseCategory.core,
      );
    });
  });

  group('ExerciseSearchHelper', () {
    test('avoids noisy fuzzy matches on short 3-char queries', () {
      final results = ExerciseSearchHelper.searchAndRank(
        query: 'row',
        candidates: kPresetExercises,
      );
      expect(results, isNotEmpty);
      expect(
        results.every((name) => name.toLowerCase().contains('row')),
        isTrue,
      );
    });

    test('ranks exact and prefix matches before substring matches', () {
      final results = ExerciseSearchHelper.searchAndRank(
        query: 'bench',
        candidates: kPresetExercises,
      );
      expect(results.first, 'Bench Press');
    });
  });
}
