import '../shared/models/fitness_models.dart';

/// Pure synthetic public-safe fixtures for 小主轻健身.
/// Never place real personal data, secrets, or internal URLs here.
class FitnessShellFixture {
  const FitnessShellFixture({
    required this.id,
    required this.nickname,
    required this.tagline,
    required this.dailyGoalMinutes,
    required this.initialReady,
    required this.initialProfile,
    this.initialShowOnboarding = false,
    this.initialDarkMode = false,
    this.initialRestSoundEnabled = true,
    this.streakDays = 12,
    this.monthMinutes = 286,
    this.completedDayIndices = const <int>[0, 1],
    this.sampleWeekPlan = kDefaultSampleWeekPlan,
    this.sampleWeights = kDefaultSampleWeights,
    this.sampleLogs = kDefaultSampleLogs,
  });

  final String id;
  final String nickname;
  final String tagline;
  final int dailyGoalMinutes;
  final bool initialReady;
  final UserProfile initialProfile;
  final bool initialShowOnboarding;
  final bool initialDarkMode;
  final bool initialRestSoundEnabled;
  final int streakDays;
  final int monthMinutes;
  final List<int> completedDayIndices;
  final WorkoutPlan sampleWeekPlan;
  final List<WeightEntry> sampleWeights;
  final List<WorkoutLog> sampleLogs;
}

const List<EquipmentItem> kEquipmentCatalog = <EquipmentItem>[
  EquipmentItem(id: 'mat', label: '瑜伽垫', category: '居家'),
  EquipmentItem(id: 'dumbbell', label: '哑铃', category: '自由重量'),
  EquipmentItem(id: 'band', label: '弹力带', category: '居家'),
  EquipmentItem(id: 'bench', label: '训练凳', category: '自由重量'),
  EquipmentItem(id: 'barbell', label: '杠铃', category: '健身房'),
  EquipmentItem(id: 'cable', label: '绳索器械', category: '健身房'),
  EquipmentItem(id: 'machine', label: '固定器械', category: '健身房'),
  EquipmentItem(id: 'pullup', label: '单杠', category: '健身房'),
];

String equipmentLabelById(String id) {
  for (final EquipmentItem item in kEquipmentCatalog) {
    if (item.id == id) {
      return item.label;
    }
  }
  return id;
}

String formatEquipmentSummary(List<String> equipmentIds) {
  if (equipmentIds.isEmpty) {
    return '仅徒手';
  }
  return equipmentIds.map(equipmentLabelById).join('、');
}

const List<MuscleGroup> kMuscleGroups = <MuscleGroup>[
  MuscleGroup(
    id: 'chest',
    label: '胸',
    anatomyParts: <String>['chest'],
    defaultSide: 'front',
  ),
  MuscleGroup(
    id: 'back',
    label: '背',
    anatomyParts: <String>['upper-back', 'trapezius', 'lower-back'],
    defaultSide: 'back',
  ),
  MuscleGroup(
    id: 'shoulders',
    label: '肩',
    anatomyParts: <String>['deltoids'],
    defaultSide: 'front',
  ),
  MuscleGroup(
    id: 'arms',
    label: '手臂',
    anatomyParts: <String>['biceps', 'triceps', 'forearm'],
    defaultSide: 'front',
  ),
  MuscleGroup(
    id: 'core',
    label: '核心',
    anatomyParts: <String>['abs', 'obliques', 'serratus', 'hip-flexors'],
    defaultSide: 'front',
  ),
  MuscleGroup(
    id: 'glutes',
    label: '臀',
    anatomyParts: <String>['gluteal'],
    defaultSide: 'back',
  ),
  MuscleGroup(
    id: 'legs',
    label: '腿',
    anatomyParts: <String>[
      'quadriceps',
      'hamstring',
      'adductors',
      'calves',
      'tibialis',
    ],
    defaultSide: 'front',
  ),
];

const List<ExerciseItem> kSampleExercises = <ExerciseItem>[
  ExerciseItem(
    id: 'incline-pushup',
    name: '上斜俯卧撑',
    muscleGroupId: 'chest',
    anatomyParts: <String>['chest', 'triceps'],
    defaultSide: 'front',
    requiredEquipmentIds: <String>[],
    difficulty: '入门',
    defaultReps: 10,
    unit: '次',
    referenceWeightKg: 0,
    avoidLimitations: <BodyLimitation>[BodyLimitation.wrist],
    cues: <String>['双手撑稳台面略宽于肩', '身体保持一条直线', '胸口靠近支撑面再平稳推起'],
    tip: '支撑面越高越轻松，先从高处开始。',
  ),
  ExerciseItem(
    id: 'db-floor-press',
    name: '哑铃地板卧推',
    muscleGroupId: 'chest',
    anatomyParts: <String>['chest', 'triceps'],
    defaultSide: 'front',
    requiredEquipmentIds: <String>['dumbbell', 'mat'],
    difficulty: '入门',
    defaultReps: 12,
    unit: '次',
    referenceWeightKg: 6,
    avoidLimitations: <BodyLimitation>[],
    cues: <String>['屈膝仰卧，肩胛轻轻贴地', '上臂触地即停，不弹震', '推起时呼气，手腕中立'],
    tip: '地面限制了下放幅度，对肩更友好。',
  ),
  ExerciseItem(
    id: 'db-row',
    name: '单臂哑铃划船',
    muscleGroupId: 'back',
    anatomyParts: <String>['upper-back', 'trapezius'],
    defaultSide: 'back',
    requiredEquipmentIds: <String>['dumbbell'],
    difficulty: '入门',
    defaultReps: 12,
    unit: '次',
    referenceWeightKg: 8,
    avoidLimitations: <BodyLimitation>[],
    cues: <String>['一手撑稳支撑物，背部平直', '肘贴近身体向后拉向髋部', '顶端停顿后缓慢放下'],
    tip: '支撑手分担重量，下背更放松。',
  ),
  ExerciseItem(
    id: 'band-face-pull',
    name: '弹力带面拉',
    muscleGroupId: 'shoulders',
    anatomyParts: <String>['deltoids', 'trapezius'],
    defaultSide: 'back',
    requiredEquipmentIds: <String>['band'],
    difficulty: '入门',
    defaultReps: 15,
    unit: '次',
    referenceWeightKg: 0,
    avoidLimitations: <BodyLimitation>[],
    cues: <String>['弹力带固定在面部高度', '拉向额头两侧，肘高于腕', '肩胛后收停 1 秒'],
    tip: '改善久坐圆肩的小帮手。',
  ),
  ExerciseItem(
    id: 'dead-bug',
    name: '死虫式',
    muscleGroupId: 'core',
    anatomyParts: <String>['abs', 'hip-flexors'],
    defaultSide: 'front',
    requiredEquipmentIds: <String>['mat'],
    difficulty: '入门',
    defaultReps: 10,
    unit: '次',
    referenceWeightKg: 0,
    avoidLimitations: <BodyLimitation>[],
    cues: <String>['下背轻贴垫面', '对侧手脚缓慢伸远', '呼气到底再收回'],
    tip: '腰离地就缩小幅度。',
  ),
  ExerciseItem(
    id: 'glute-bridge',
    name: '臀桥',
    muscleGroupId: 'glutes',
    anatomyParts: <String>['gluteal', 'hamstring'],
    defaultSide: 'back',
    requiredEquipmentIds: <String>['mat'],
    difficulty: '入门',
    defaultReps: 15,
    unit: '次',
    referenceWeightKg: 0,
    avoidLimitations: <BodyLimitation>[],
    cues: <String>['脚跟靠近臀部，与髋同宽', '呼气抬髋，顶端夹臀 2 秒', '肋骨下沉不顶腰'],
    tip: '对膝很友好的臀部唤醒动作。',
  ),
  ExerciseItem(
    id: 'box-squat',
    name: '坐姿起立深蹲',
    muscleGroupId: 'legs',
    anatomyParts: <String>['quadriceps', 'gluteal'],
    defaultSide: 'front',
    requiredEquipmentIds: <String>[],
    difficulty: '入门',
    defaultReps: 12,
    unit: '次',
    referenceWeightKg: 0,
    avoidLimitations: <BodyLimitation>[],
    cues: <String>['站在稳固椅子前', '臀向后轻触椅面即起', '膝盖朝脚尖方向'],
    tip: '椅子越高对膝压力越小。',
  ),
  ExerciseItem(
    id: 'calf-raise',
    name: '站姿提踵',
    muscleGroupId: 'legs',
    anatomyParts: <String>['calves'],
    defaultSide: 'back',
    requiredEquipmentIds: <String>[],
    difficulty: '入门',
    defaultReps: 18,
    unit: '次',
    referenceWeightKg: 0,
    avoidLimitations: <BodyLimitation>[],
    cues: <String>['扶墙站稳', '脚跟抬到最高停 1 秒', '缓慢落回'],
    tip: '久坐后做也很舒服。',
  ),
  ExerciseItem(
    id: 'db-curl',
    name: '哑铃弯举',
    muscleGroupId: 'arms',
    anatomyParts: <String>['biceps', 'forearm'],
    defaultSide: 'front',
    requiredEquipmentIds: <String>['dumbbell'],
    difficulty: '入门',
    defaultReps: 12,
    unit: '次',
    referenceWeightKg: 5,
    avoidLimitations: <BodyLimitation>[],
    cues: <String>['上臂贴住身体两侧', '屈肘举起不晃腰', '缓慢放下'],
    tip: '手腕保持中立。',
  ),
  ExerciseItem(
    id: 'lat-pulldown',
    name: '高位下拉',
    muscleGroupId: 'back',
    anatomyParts: <String>['upper-back'],
    defaultSide: 'back',
    requiredEquipmentIds: <String>['machine'],
    difficulty: '入门',
    defaultReps: 12,
    unit: '次',
    referenceWeightKg: 25,
    avoidLimitations: <BodyLimitation>[],
    cues: <String>['大腿固定，挺胸微后倾', '肘向下向后拉至锁骨', '还原不耸肩'],
    tip: '不要拉到颈后。',
  ),
  ExerciseItem(
    id: 'bench-press',
    name: '杠铃卧推',
    muscleGroupId: 'chest',
    anatomyParts: <String>['chest', 'triceps', 'deltoids'],
    defaultSide: 'front',
    requiredEquipmentIds: <String>['barbell', 'bench'],
    difficulty: '进阶',
    defaultReps: 8,
    unit: '次',
    referenceWeightKg: 25,
    avoidLimitations: <BodyLimitation>[
      BodyLimitation.shoulder,
      BodyLimitation.wrist,
    ],
    cues: <String>['脚踩实，肩胛后缩下沉', '杠铃落向胸中部', '推起时不耸肩'],
    tip: '重量较大时请使用保护架。',
  ),
  ExerciseItem(
    id: 'pull-up',
    name: '引体向上',
    muscleGroupId: 'back',
    anatomyParts: <String>['upper-back', 'biceps'],
    defaultSide: 'back',
    requiredEquipmentIds: <String>['pullup'],
    difficulty: '挑战',
    defaultReps: 6,
    unit: '次',
    referenceWeightKg: 0,
    avoidLimitations: <BodyLimitation>[
      BodyLimitation.shoulder,
      BodyLimitation.wrist,
    ],
    cues: <String>['先沉肩再屈肘上拉', '身体避免大幅摆动', '控制下放'],
    tip: '可套弹力带辅助。',
  ),
];

const WorkoutPlan kDefaultSampleWeekPlan = WorkoutPlan(
  id: 'week-2026-12-07',
  weekLabel: '本周 12/7 – 12/13',
  source: '小主示例排期',
  sessions: <WorkoutSessionPlan>[
    WorkoutSessionPlan(
      dayIndex: 0,
      title: '肩背舒展力量',
      estimatedMinutes: 26,
      exerciseIds: <String>['db-row', 'band-face-pull', 'db-floor-press'],
    ),
    WorkoutSessionPlan(
      dayIndex: 1,
      title: '核心稳定',
      estimatedMinutes: 18,
      exerciseIds: <String>['dead-bug', 'glute-bridge'],
    ),
    WorkoutSessionPlan(
      dayIndex: 2,
      title: '臀腿唤醒',
      estimatedMinutes: 28,
      exerciseIds: <String>['glute-bridge', 'box-squat', 'calf-raise'],
    ),
    WorkoutSessionPlan(
      dayIndex: 4,
      title: '上肢轻力量',
      estimatedMinutes: 26,
      exerciseIds: <String>['db-floor-press', 'db-row', 'db-curl'],
    ),
    WorkoutSessionPlan(
      dayIndex: 5,
      title: '全身轻循环',
      estimatedMinutes: 30,
      exerciseIds: <String>['box-squat', 'incline-pushup', 'dead-bug'],
    ),
  ],
);

const List<WeightEntry> kDefaultSampleWeights = <WeightEntry>[
  WeightEntry(dateIso: '2026-11-20', weightKg: 55.6),
  WeightEntry(dateIso: '2026-11-24', weightKg: 55.4),
  WeightEntry(dateIso: '2026-11-28', weightKg: 55.1),
  WeightEntry(dateIso: '2026-12-02', weightKg: 54.6),
  WeightEntry(dateIso: '2026-12-05', weightKg: 54.5),
  WeightEntry(dateIso: '2026-12-09', weightKg: 54.2),
];

const List<WorkoutLog> kDefaultSampleLogs = <WorkoutLog>[
  WorkoutLog(
    id: 'log-2026-12-07',
    dateIso: '2026-12-07',
    sessionTitle: '肩背舒展力量',
    durationMinutes: 26,
    completedSets: 9,
    exerciseIds: <String>['db-row', 'band-face-pull', 'db-floor-press'],
    feeling: 'right',
  ),
  WorkoutLog(
    id: 'log-2026-12-08',
    dateIso: '2026-12-08',
    sessionTitle: '核心稳定',
    durationMinutes: 18,
    completedSets: 6,
    exerciseIds: <String>['dead-bug', 'glute-bridge'],
    feeling: 'easy',
  ),
];

const String defaultFitnessFixtureId = 'fitness-starter@1';

const Map<String, FitnessShellFixture> fitnessShellFixtures =
    <String, FitnessShellFixture>{
      'fitness-starter@1': FitnessShellFixture(
        id: 'fitness-starter@1',
        nickname: '小主体验官',
        tagline: '轻盈开启每日微运动',
        dailyGoalMinutes: 15,
        initialReady: false,
        initialProfile: UserProfile(
          nickname: '小主体验官',
          signature: '慢慢来，也很快',
          gender: BodyGender.female,
          age: 28,
          heightCm: 164,
          weightKg: 54.2,
          goal: FitnessGoal.tone,
          intensity: TrainingIntensity.moderate,
          limitations: <BodyLimitation>[BodyLimitation.knee],
          limitationNote: '下楼梯偶尔发酸',
          scene: TrainingScene.home,
          equipmentIds: <String>['mat', 'dumbbell', 'band'],
          avatar: AvatarConfig.preset('dawn'),
          onboardingCompleted: true,
        ),
      ),
      'fitness-ready@1': FitnessShellFixture(
        id: 'fitness-ready@1',
        nickname: '轻健身新伙伴',
        tagline: '今天状态在线，随时开练',
        dailyGoalMinutes: 20,
        initialReady: true,
        initialProfile: UserProfile(
          nickname: '轻健身新伙伴',
          signature: '保持节奏，轻盈进步',
          gender: BodyGender.male,
          age: 30,
          heightCm: 175,
          weightKg: 68.5,
          goal: FitnessGoal.strength,
          intensity: TrainingIntensity.moderate,
          limitations: <BodyLimitation>[],
          limitationNote: '',
          scene: TrainingScene.home,
          equipmentIds: <String>['mat', 'dumbbell', 'band'],
          avatar: AvatarConfig.preset('cocoa'),
          onboardingCompleted: true,
        ),
      ),
      'fitness-onboarding@1': FitnessShellFixture(
        id: 'fitness-onboarding@1',
        nickname: '小主体验官',
        tagline: '轻盈开启每日微运动',
        dailyGoalMinutes: 15,
        initialReady: false,
        initialShowOnboarding: true,
        initialProfile: UserProfile(
          nickname: '小主体验官',
          signature: '慢慢来，也很快',
          gender: BodyGender.female,
          age: 28,
          heightCm: 164,
          weightKg: 54.2,
          goal: FitnessGoal.tone,
          intensity: TrainingIntensity.moderate,
          limitations: <BodyLimitation>[],
          limitationNote: '',
          scene: TrainingScene.body,
          equipmentIds: <String>[],
          avatar: AvatarConfig.preset('dawn'),
          onboardingCompleted: false,
        ),
      ),
    };

FitnessShellFixture resolveFitnessFixture(String? fixtureId) {
  final String normalized = (fixtureId ?? '').trim();
  return fitnessShellFixtures[normalized] ??
      fitnessShellFixtures[defaultFitnessFixtureId]!;
}
