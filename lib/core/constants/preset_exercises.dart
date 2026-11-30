/// Shared exercise categories used across exercise pickers, stats PR lists, and muscle analytics.
enum ExerciseCategory {
  chest,
  back,
  legs,
  shoulders,
  arms,
  core,
  other;

  String label(bool isThai) {
    switch (this) {
      case ExerciseCategory.chest:
        return isThai ? 'อก' : 'Chest';
      case ExerciseCategory.back:
        return isThai ? 'หลัง' : 'Back';
      case ExerciseCategory.legs:
        return isThai ? 'ขา' : 'Legs';
      case ExerciseCategory.shoulders:
        return isThai ? 'ไหล่' : 'Shoulders';
      case ExerciseCategory.arms:
        return isThai ? 'แขน' : 'Arms';
      case ExerciseCategory.core:
        return isThai ? 'ท้อง' : 'Core';
      case ExerciseCategory.other:
        return isThai ? 'อื่นๆ' : 'Other';
    }
  }
}

/// Categorized preset exercises for clean, scannable filtering.
const Map<ExerciseCategory, List<String>> kCategorizedPresetExercises = {
  ExerciseCategory.chest: [
    'Bench Press',
    'Incline Bench Press',
    'Dumbbell Bench Press',
    'Incline Dumbbell Press',
    'Chest Flyes',
    'Cable Flyes',
    'Pec Dec',
    'Push-up',
    'Chest Dips',
    'Decline Bench Press',
  ],
  ExerciseCategory.back: [
    'Lat Pulldown',
    'Pull-up',
    'Chin-up',
    'Barbell Row',
    'Dumbbell Row',
    'Seated Cable Row',
    'Deadlift',
    'T-Bar Row',
    'Face Pull',
    'Hyperextension',
  ],
  ExerciseCategory.legs: [
    'Barbell Squat',
    'Goblet Squat',
    'Leg Press',
    'Romanian Deadlift',
    'Leg Extension',
    'Lying Leg Curl',
    'Seated Leg Curl',
    'Calf Raise',
    'Bulgarian Split Squat',
    'Walking Lunge',
  ],
  ExerciseCategory.shoulders: [
    'Overhead Press (OHP)',
    'Dumbbell Shoulder Press',
    'Lateral Raise',
    'Front Raise',
    'Rear Delt Fly',
    'Arnold Press',
    'Barbell Shrug',
  ],
  ExerciseCategory.arms: [
    'Barbell Curl',
    'Dumbbell Bicep Curl',
    'Hammer Curl',
    'Preacher Curl',
    'Tricep Pushdown',
    'Skullcrusher',
    'Overhead Tricep Extension',
    'Tricep Dips',
  ],
  ExerciseCategory.core: [
    'Cable Crunch',
    'Hanging Leg Raise',
    'Plank',
    'Ab Wheel Rollout',
    'Russian Twist',
  ],
};

/// Flat list of all preset exercises (derived from categorized map).
final List<String> kPresetExercises = [
  for (final list in kCategorizedPresetExercises.values) ...list,
];

final Map<String, ExerciseCategory> _presetCategoryLookup = {
  for (final entry in kCategorizedPresetExercises.entries)
    for (final name in entry.value) name.toLowerCase(): entry.key,
};

/// Classifies any exercise name (preset or custom) into an [ExerciseCategory].
ExerciseCategory classifyExerciseCategory(String name) {
  final n = name.trim().toLowerCase();
  final exact = _presetCategoryLookup[n];
  if (exact != null) return exact;

  if (n.contains('crunch') ||
      n.contains('plank') ||
      n.contains('ab ') ||
      n.contains('abs') ||
      n.contains('russian twist') ||
      n.contains('core') ||
      n.contains('hanging leg')) {
    return ExerciseCategory.core;
  }
  if (n.contains('curl') && !n.contains('leg curl') ||
      n.contains('tricep') ||
      n.contains('bicep') ||
      n.contains('skullcrusher') ||
      n.contains('pushdown') ||
      n.contains('preacher') ||
      n.contains('hammer')) {
    return ExerciseCategory.arms;
  }
  if (n.contains('squat') ||
      n.contains('leg') ||
      n.contains('lunge') ||
      n.contains('calf') ||
      n.contains('rdl') ||
      n.contains('romanian') ||
      n.contains('hip') ||
      n.contains('glute') ||
      n.contains('hamstring')) {
    return ExerciseCategory.legs;
  }
  if (n.contains('shoulder') ||
      n.contains('ohp') ||
      n.contains('overhead press') ||
      n.contains('lateral raise') ||
      n.contains('front raise') ||
      n.contains('rear delt') ||
      n.contains('arnold') ||
      n.contains('shrug')) {
    return ExerciseCategory.shoulders;
  }
  if (n.contains('row') ||
      n.contains('pull') ||
      n.contains('lat') ||
      n.contains('chin-up') ||
      n.contains('deadlift') ||
      n.contains('face pull') ||
      n.contains('back') ||
      n.contains('hyperextension')) {
    return ExerciseCategory.back;
  }
  if (n.contains('bench') ||
      n.contains('chest') ||
      n.contains('pec') ||
      n.contains('fly') ||
      n.contains('push-up') ||
      n.contains('pushup') ||
      n.contains('dip')) {
    return ExerciseCategory.chest;
  }
  return ExerciseCategory.other;
}
