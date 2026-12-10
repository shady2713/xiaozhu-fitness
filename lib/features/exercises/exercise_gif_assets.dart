/// Offline exercise demonstration GIF asset mapping for all 168 catalog exercises.
///
/// Assets live under [kExerciseGifAssetDir] and are licensed under CC BY-SA 4.0
/// (Everkinetic / Workout Guide, see `assets/exercises/ATTRIBUTION.md`).
const String kExerciseGifAssetDir = 'assets/exercises';

/// Lightweight attribution caption displayed on exercise GIF demonstration cards.
const String kExerciseGifAttribution =
    '动作示意图 · Everkinetic / Workout Guide (CC BY-SA 4.0)';

/// Type-safe mapping from every catalog exercise ID to its offline GIF slug.
///
/// Mirrors `assets/exercises/mapping.json` 1:1.
const Map<String, String> kExerciseGifSlugById = <String, String>{
  // Chest (24)
  'incline-pushup': 'incline-push-up',
  'wall-pushup': 'wall-push-up',
  'knee-pushup': 'knee-push-up',
  'standard-pushup': 'push-up',
  'wide-pushup': 'wide-push-up',
  'decline-pushup': 'decline-push-up',
  'negative-pushup': 'push-up',
  'pushup-hold': 'push-up',
  'db-floor-press': 'dumbbell-bench-press',
  'db-floor-fly': 'dumbbell-fly',
  'db-squeeze-press': 'dumbbell-bench-press',
  'band-chest-press': 'cable-fly',
  'band-chest-fly': 'cable-fly',
  'band-pushup': 'weighted-push-up',
  'bench-press': 'bench-press',
  'incline-barbell-press': 'incline-bench-press',
  'db-bench-press': 'dumbbell-bench-press',
  'incline-db-press': 'incline-dumbbell-press',
  'db-bench-fly': 'dumbbell-fly',
  'db-pullover': 'dumbbell-bench-press',
  'cable-crossover': 'cable-fly',
  'low-cable-fly': 'incline-cable-fly',
  'machine-chest-press': 'machine-chest-press',
  'pec-deck-fly': 'pec-deck',

  // Back (24)
  'db-row': 'one-arm-dumbbell-row',
  'prone-y-raise': 'prone-y-raise',
  'prone-w-squeeze': 'reverse-snow-angel',
  'superman-lift': 'superman',
  'superman-hold': 'superman-hold',
  'swimmer-back': 'reverse-snow-angel',
  'bird-dog-row': 'bird-dog',
  'towel-lat-slide': 'towel-row',
  'band-seated-row': 'banded-row',
  'band-lat-pulldown': 'banded-lat-pulldown',
  'band-pull-apart': 'band-pull-apart',
  'band-straight-arm-pulldown': 'straight-arm-pulldown',
  'db-bent-row': 'dumbbell-bent-over-row',
  'db-renegade-row': 'one-arm-dumbbell-row',
  'lat-pulldown': 'lat-pulldown',
  'close-grip-pulldown': 'close-grip-lat-pulldown',
  'pull-up': 'pull-up',
  'chin-up': 'chin-up',
  'inverted-row': 'inverted-row',
  'seated-cable-row': 'seated-row',
  'cable-straight-arm-pulldown': 'straight-arm-pulldown',
  'barbell-bent-row': 'barbell-row',
  'chest-supported-db-row': 'chest-supported-row',
  'machine-seated-row': 'machine-row',

  // Shoulders (24)
  'band-face-pull': 'banded-face-pull',
  'wall-angel': 'prone-y-raise',
  'arm-circle-burn': 'arm-circles',
  'scapular-pushup': 'scapular-push-up',
  'pike-pushup': 'pike-push-up',
  'prone-t-raise': 'prone-t-raise',
  'db-lateral-raise': 'lateral-raise',
  'db-front-raise': 'front-raise',
  'db-overhead-press': 'standing-dumbbell-press',
  'db-arnold-press': 'arnold-press',
  'db-rear-delt-fly': 'bent-over-rear-delt-raise',
  'db-scaption-raise': 'lateral-raise',
  'band-lateral-raise': 'lateral-raise',
  'band-overhead-press': 'overhead-press',
  'seated-db-shoulder-press': 'seated-dumbbell-press',
  'incline-rear-delt-fly': 'rear-delt-fly',
  'barbell-overhead-press': 'overhead-press',
  'cable-face-pull': 'face-pull',
  'cable-lateral-raise': 'cable-lateral-raise',
  'cable-rear-delt-fly': 'cable-rear-delt-fly',
  'cable-front-raise': 'cable-front-raise',
  'machine-shoulder-press': 'machine-shoulder-press',
  'machine-lateral-raise': 'machine-lateral-raise',
  'reverse-pec-deck': 'reverse-pec-deck',

  // Arms (24)
  'db-curl': 'bicep-curl',
  'db-hammer-curl': 'hammer-curl',
  'db-concentration-curl': 'concentration-curl',
  'db-zottman-curl': 'reverse-curl',
  'db-overhead-triceps': 'dumbbell-overhead-tricep-extension',
  'db-kickback': 'tricep-kickback',
  'db-floor-skullcrusher': 'dumbbell-skull-crusher',
  'db-wrist-curl': 'wrist-curl',
  'band-biceps-curl': 'bicep-curl',
  'band-triceps-pushdown': 'tricep-pushdown',
  'band-overhead-triceps': 'overhead-tricep-extension',
  'diamond-pushup': 'diamond-push-up',
  'triceps-floor-dip': 'chair-dip',
  'towel-isometric-curl': 'bicep-curl',
  'bench-dip': 'bench-dip',
  'incline-db-curl': 'incline-dumbbell-curl',
  'barbell-curl': 'ez-bar-curl',
  'barbell-skullcrusher': 'skull-crusher',
  'close-grip-bench-press': 'close-grip-bench-press',
  'cable-biceps-curl': 'cable-curl',
  'cable-hammer-curl': 'rope-hammer-curl',
  'cable-triceps-pushdown': 'rope-tricep-pushdown',
  'cable-overhead-triceps': 'overhead-tricep-extension',
  'machine-preacher-curl': 'preacher-curl',

  // Core (24)
  'dead-bug': 'dead-bug',
  'forearm-plank': 'plank',
  'side-plank': 'side-plank',
  'hollow-body-hold': 'hollow-body-hold',
  'heel-tap-crunch': 'heel-tap',
  'curl-up-crunch': 'crunch',
  'reverse-crunch': 'reverse-crunch',
  'bicycle-crunch': 'bicycle-crunch',
  'flutter-kicks': 'flutter-kick',
  'leg-raise-bent': 'lying-leg-raise',
  'mountain-climber': 'mountain-climber',
  'plank-shoulder-tap': 'plank-shoulder-tap',
  'russian-twist-bw': 'russian-twist',
  'band-pallof-press': 'banded-pallof-press',
  'band-woodchop': 'banded-woodchop',
  'db-suitcase-carry': 'farmer-carry',
  'cable-crunch': 'cable-crunch',
  'cable-pallof-press': 'pallof-press',
  'cable-woodchop': 'cable-woodchop',
  'hanging-knee-raise': 'hanging-knee-raise',
  'hanging-leg-raise': 'hanging-leg-raise',
  'bench-leg-raise': 'lying-leg-raise',
  'bench-v-tuck': 'seated-knee-tuck',
  'machine-ab-crunch': 'weighted-crunch',

  // Glutes (24)
  'glute-bridge': 'glute-bridge',
  'single-leg-glute-bridge': 'single-leg-glute-bridge',
  'frog-pump': 'frog-pump',
  'glute-bridge-hold': 'glute-bridge-march',
  'clamshell': 'clamshell',
  'side-lying-leg-lift': 'side-lying-leg-raise',
  'donkey-kick': 'donkey-kick',
  'fire-hydrant': 'fire-hydrant',
  'standing-glute-kickback': 'banded-kickback',
  'band-monster-walk': 'banded-monster-walk',
  'band-glute-bridge': 'banded-glute-bridge',
  'band-clamshell': 'banded-clamshell',
  'band-standing-abduction': 'banded-standing-hip-abduction',
  'db-glute-bridge': 'dumbbell-glute-bridge',
  'db-romanian-deadlift': 'dumbbell-romanian-deadlift',
  'db-hip-thrust': 'dumbbell-hip-thrust',
  'barbell-hip-thrust': 'hip-thrust',
  'barbell-romanian-deadlift': 'romanian-deadlift',
  'sumo-barbell-deadlift': 'sumo-deadlift',
  'cable-kickback': 'cable-kickback',
  'cable-pull-through': 'cable-pull-through',
  'cable-hip-abduction': 'cable-standing-hip-abduction',
  'machine-hip-abduction': 'hip-abduction-machine',
  'machine-glute-kickback': 'machine-glute-kickback',

  // Legs (24)
  'box-squat': 'bodyweight-squat',
  'calf-raise': 'calf-raise',
  'bodyweight-squat': 'bodyweight-squat',
  'sumo-squat': 'dumbbell-sumo-squat',
  'wall-sit': 'wall-sit',
  'reverse-lunge': 'reverse-lunge',
  'split-squat': 'split-squat',
  'lateral-lunge': 'lateral-lunge',
  'squat-jump': 'jump-squat',
  'single-leg-calf-raise': 'single-leg-calf-raise',
  'hamstring-walkout': 'lying-hamstring-walkout',
  'db-goblet-squat': 'goblet-squat',
  'db-reverse-lunge': 'reverse-lunge',
  'band-squat': 'banded-squat',
  'bulgarian-split-squat': 'bulgarian-split-squat',
  'bench-step-up': 'step-up',
  'barbell-back-squat': 'squat',
  'barbell-front-squat': 'front-squat',
  'leg-press-machine': 'leg-press',
  'leg-extension-machine': 'leg-extension',
  'seated-leg-curl': 'seated-leg-curl',
  'lying-leg-curl': 'lying-leg-curl',
  'machine-hip-adduction': 'hip-adduction-machine',
  'cable-goblet-squat': 'goblet-squat',
};

/// Accuracy classification of an exercise's bundled offline GIF demonstration.
enum ExerciseGifMatchType {
  /// Bundled GIF matches the target exercise's primary movement pattern closely.
  exact,

  /// No 1:1 GIF exists in the offline bundle; GIF only illustrates a related
  /// muscle/movement reference and users should follow the written cues.
  approximate,
}

/// Curated GIF slug overrides that correct clear mismatches from the baseline
/// `assets/exercises/mapping.json` using closer bundled offline GIFs.
const Map<String, String> kExerciseGifSlugOverrides = <String, String>{
  'glute-bridge-hold': 'glute-bridge',
  'band-chest-press': 'machine-chest-press',
};

/// Exercises whose bundled offline GIF is only an approximate movement reference.
const Set<String> kApproximateExerciseGifIds = <String>{
  'wall-angel',
  'db-pullover',
  'band-chest-press',
  'db-renegade-row',
  'glute-bridge-hold',
  'towel-isometric-curl',
  'triceps-floor-dip',
  'towel-lat-slide',
  'db-zottman-curl',
  'machine-ab-crunch',
};

/// Returns the baseline GIF slug from [kExerciseGifSlugById] for [exerciseId],
/// or `null` if unmapped.
String? exerciseGifSlugFor(String exerciseId) =>
    kExerciseGifSlugById[exerciseId];

/// Returns the effective runtime GIF slug for [exerciseId] after applying
/// curated corrections in [kExerciseGifSlugOverrides], or `null` if unmapped.
String? resolvedExerciseGifSlugFor(String exerciseId) =>
    kExerciseGifSlugOverrides[exerciseId] ?? kExerciseGifSlugById[exerciseId];

/// Returns whether [exerciseId]'s bundled GIF is an exact or approximate match.
ExerciseGifMatchType exerciseGifMatchTypeFor(String exerciseId) {
  return kApproximateExerciseGifIds.contains(exerciseId)
      ? ExerciseGifMatchType.approximate
      : ExerciseGifMatchType.exact;
}

/// Returns `true` when [exerciseId] only has an approximate reference GIF.
bool isApproximateExerciseGif(String exerciseId) =>
    exerciseGifMatchTypeFor(exerciseId) == ExerciseGifMatchType.approximate;

/// Returns the bundled offline asset path (`assets/exercises/<slug>.gif`) for
/// [exerciseId], or `null` if [exerciseId] has no mapped GIF.
String? exerciseGifAssetPath(String exerciseId) {
  final String? slug = resolvedExerciseGifSlugFor(exerciseId);
  if (slug == null || slug.isEmpty) {
    return null;
  }
  return '$kExerciseGifAssetDir/$slug.gif';
}
