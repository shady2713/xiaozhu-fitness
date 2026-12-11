import 'package:flutter/foundation.dart';

import '../../app/shell_controller.dart';
import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';
import '../exercises/exercise_catalog.dart';
import '../exercises/exercise_models.dart';
import 'byok_client.dart';
import 'coach_knowledge_and_guardrail.dart';
import 'coach_plan_engine.dart';

enum CoachMessageRole { user, assistant }

@immutable
class CoachMessage {
  const CoachMessage({
    required this.id,
    required this.role,
    required this.paragraphs,
    this.bullets = const <String>[],
    this.sourceLabel,
    this.isGuardrail = false,
    this.aboutExerciseName,
    this.draft,
  });

  final String id;
  final CoachMessageRole role;
  final List<String> paragraphs;
  final List<String> bullets;
  final String? sourceLabel;
  final bool isGuardrail;
  final String? aboutExerciseName;
  final PlanDraft? draft;

  CoachMessage copyWith({PlanDraft? draft}) {
    return CoachMessage(
      id: id,
      role: role,
      paragraphs: paragraphs,
      bullets: bullets,
      sourceLabel: sourceLabel,
      isGuardrail: isGuardrail,
      aboutExerciseName: aboutExerciseName,
      draft: draft ?? this.draft,
    );
  }
}

class CoachController extends ChangeNotifier {
  CoachController({
    required ShellController shellController,
    ByokLlmClient? byokClient,
  }) : _shell = shellController,
       _byokClient = byokClient ?? ByokLlmClient(),
       _ownsClient = byokClient == null;

  final ShellController _shell;
  final ByokLlmClient _byokClient;
  final bool _ownsClient;

  final List<CoachMessage> _messages = <CoachMessage>[];
  bool _isBusy = false;
  int _nextId = 1;
  String? _statusNotice;

  List<CoachMessage> get messages => List<CoachMessage>.unmodifiable(_messages);
  bool get isBusy => _isBusy;
  String? get statusNotice => _statusNotice;

  @override
  void dispose() {
    if (_ownsClient) {
      _byokClient.close();
    }
    super.dispose();
  }

  Future<void> sendMessage(String rawQuery) async {
    final String query = rawQuery.trim();
    if (query.isEmpty || _isBusy) {
      return;
    }

    final String boundedQuery = query.length > 200
        ? query.substring(0, 200)
        : query;
    final CoachExerciseContext? activeContext = _shell.coachExerciseContext;

    _messages.add(
      CoachMessage(
        id: 'm-${_nextId++}',
        role: CoachMessageRole.user,
        paragraphs: <String>[boundedQuery],
        aboutExerciseName: activeContext?.exerciseName,
      ),
    );
    _trimHistory();
    _statusNotice = null;
    _isBusy = true;
    notifyListeners();

    try {
      final CoachMessage reply = await _generateReply(
        query: boundedQuery,
        activeContext: activeContext,
      );
      _messages.add(reply);
      _trimHistory();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  String? swapDraftExercise({
    required String messageId,
    required int dayIndexInDraft,
    required int exerciseIndexInDay,
  }) {
    final int msgIndex = _messages.indexWhere(
      (CoachMessage m) => m.id == messageId,
    );
    if (msgIndex < 0) {
      return null;
    }
    final PlanDraft? draft = _messages[msgIndex].draft;
    if (draft == null ||
        draft.applied ||
        dayIndexInDraft < 0 ||
        dayIndexInDraft >= draft.days.length) {
      return null;
    }
    final DraftDayPlan day = draft.days[dayIndexInDraft];
    if (exerciseIndexInDay < 0 || exerciseIndexInDay >= day.exercises.length) {
      return null;
    }

    final DraftExerciseSlot currentSlot = day.exercises[exerciseIndexInDay];
    final ExerciseEntry? currentEntry = currentSlot.entry;
    final ExerciseEntry? replacement = CoachPlanEngine.findCompliantSwap(
      currentExerciseId: currentSlot.exerciseId,
      excludeIds: day.exerciseIds,
      profile: _shell.profile,
    );

    if (replacement == null) {
      _statusNotice = '按当前器材与护关节限制，该肌群暂无其他可替换动作';
      notifyListeners();
      return _statusNotice;
    }

    final List<DraftExerciseSlot> updatedSlots = List<DraftExerciseSlot>.from(
      day.exercises,
    );
    updatedSlots[exerciseIndexInDay] = DraftExerciseSlot(
      exerciseId: replacement.id,
      reps: replacement.defaultReps,
    );

    final List<DraftDayPlan> updatedDays = List<DraftDayPlan>.from(draft.days);
    updatedDays[dayIndexInDraft] = day.copyWith(exercises: updatedSlots);

    _messages[msgIndex] = _messages[msgIndex].copyWith(
      draft: draft.copyWith(days: updatedDays),
    );
    final String fromName = currentEntry?.name ?? currentSlot.exerciseId;
    _statusNotice = '「$fromName」已换为同肌群动作「${replacement.name}」';
    notifyListeners();
    return _statusNotice;
  }

  void adjustDraftSets({required String messageId, required int delta}) {
    final int msgIndex = _messages.indexWhere(
      (CoachMessage m) => m.id == messageId,
    );
    if (msgIndex < 0) {
      return;
    }
    final PlanDraft? draft = _messages[msgIndex].draft;
    if (draft == null || draft.applied) {
      return;
    }
    final int nextSets = (draft.setsPerExercise + delta).clamp(2, 5);
    if (nextSets == draft.setsPerExercise) {
      return;
    }
    _messages[msgIndex] = _messages[msgIndex].copyWith(
      draft: draft.copyWith(setsPerExercise: nextSets),
    );
    _statusNotice = '已将草案调整为每动作 $nextSets 组';
    notifyListeners();
  }

  void adjustDraftExerciseReps({
    required String messageId,
    required int dayIndexInDraft,
    required int exerciseIndexInDay,
    required int delta,
  }) {
    final int msgIndex = _messages.indexWhere(
      (CoachMessage m) => m.id == messageId,
    );
    if (msgIndex < 0) {
      return;
    }
    final PlanDraft? draft = _messages[msgIndex].draft;
    if (draft == null ||
        draft.applied ||
        dayIndexInDraft < 0 ||
        dayIndexInDraft >= draft.days.length) {
      return;
    }
    final DraftDayPlan day = draft.days[dayIndexInDraft];
    if (exerciseIndexInDay < 0 || exerciseIndexInDay >= day.exercises.length) {
      return;
    }
    final DraftExerciseSlot slot = day.exercises[exerciseIndexInDay];
    final int nextReps = (slot.reps + delta).clamp(4, 60);
    if (nextReps == slot.reps) {
      return;
    }
    final List<DraftExerciseSlot> updatedSlots = List<DraftExerciseSlot>.from(
      day.exercises,
    );
    updatedSlots[exerciseIndexInDay] = slot.copyWith(reps: nextReps);
    final List<DraftDayPlan> updatedDays = List<DraftDayPlan>.from(draft.days);
    updatedDays[dayIndexInDraft] = day.copyWith(exercises: updatedSlots);

    _messages[msgIndex] = _messages[msgIndex].copyWith(
      draft: draft.copyWith(days: updatedDays),
    );
    notifyListeners();
  }

  bool applyDraft(String messageId) {
    final int msgIndex = _messages.indexWhere(
      (CoachMessage m) => m.id == messageId,
    );
    if (msgIndex < 0) {
      return false;
    }
    final PlanDraft? draft = _messages[msgIndex].draft;
    if (draft == null || draft.applied) {
      return false;
    }

    _shell.applyWeeklyPlanDraft(draft);
    _messages[msgIndex] = _messages[msgIndex].copyWith(
      draft: draft.copyWith(applied: true),
    );
    _statusNotice = '已应用到本周排期，可去「今日」查看最新训练';
    notifyListeners();
    return true;
  }

  Future<CoachMessage> _generateReply({
    required String query,
    required CoachExerciseContext? activeContext,
  }) async {
    final UserProfile profile = _shell.profile;
    final String? recentFeeling = _shell.weeklySchedule.recentFeeling;
    final ExerciseEntry? namedExercise = _findMentionedExercise(query);

    // 1. Pre-flight strict domain & safety guardrail (always runs before local or remote LLM).
    final GuardrailResult guard = CoachGuardrail.evaluate(
      query,
      hasExerciseContext: activeContext != null,
      mentionsKnownExercise: namedExercise != null,
    );
    if (guard.isBlocked) {
      return CoachMessage(
        id: 'm-${_nextId++}',
        role: CoachMessageRole.assistant,
        paragraphs: guard.paragraphs,
        sourceLabel: guard.sourceLabel,
        isGuardrail: true,
      );
    }

    final bool planRequest = CoachGuardrail.isPlanRequest(query);
    final List<KnowledgeRetrievalHit> ragHits = CoachKnowledgeBase.retrieve(
      query: query,
      profile: profile,
      recentFeeling: recentFeeling,
    );

    // 2. If user enabled local BYOK with valid credentials, try remote LLM with RAG + anti-hallucination guard.
    if (_shell.byokConfig.isReadyForRemote) {
      final ByokReplyOutcome? remote = await _byokClient.ask(
        config: _shell.byokConfig,
        query: query,
        profile: profile,
        ragHits: ragHits,
        isPlanRequest: planRequest,
        completedDays: _shell.weeklySchedule.completedDays,
        recentFeeling: recentFeeling,
        exerciseContextNote: activeContext == null
            ? null
            : '${activeContext.exerciseName}（主练${activeContext.muscleGroupLabel}，器材：${activeContext.equipmentSummary}）',
        latestWorkoutSummary: _buildLatestWorkoutSummary(recentFeeling),
      );
      if (remote != null) {
        return CoachMessage(
          id: 'm-${_nextId++}',
          role: CoachMessageRole.assistant,
          paragraphs: remote.paragraphs,
          sourceLabel: remote.sourceLabel,
          draft: remote.draft,
        );
      }
    }

    // 3. Deterministic On-Device fallback engine (always offline-capable & zero hallucination).
    return _buildDeterministicLocalReply(
      query: query,
      profile: profile,
      recentFeeling: recentFeeling,
      activeContext: activeContext,
      namedExercise: namedExercise,
      planRequest: planRequest,
      ragHits: ragHits,
    );
  }

  String? _buildLatestWorkoutSummary(String? recentFeeling) {
    if (_shell.workoutLogs.isEmpty) {
      return null;
    }
    final WorkoutLog latest = _shell.workoutLogs.first;
    final String feelingCode = latest.feeling ?? recentFeeling ?? '';
    final String feelingLabel = switch (feelingCode) {
      'easy' => '轻松',
      'right' => '刚好',
      'tired' => '偏累',
      _ => '未填写',
    };
    final String exerciseNames = latest.exerciseIds.isEmpty
        ? '未记录具体动作'
        : latest.exerciseIds
              .map((String id) => ExerciseCatalog.byId(id)?.name ?? id)
              .join('、');
    return '课表「${latest.sessionTitle}」（${latest.dateIso}），实际时长 ${latest.durationMinutes} 分钟，完成 ${latest.completedSets} 组，体感：$feelingLabel，动作：$exerciseNames，当前连续打卡 ${_shell.streakDays} 天';
  }

  CoachMessage _buildDeterministicLocalReply({
    required String query,
    required UserProfile profile,
    required String? recentFeeling,
    required CoachExerciseContext? activeContext,
    required ExerciseEntry? namedExercise,
    required bool planRequest,
    required List<KnowledgeRetrievalHit> ragHits,
  }) {
    if (CoachGuardrail.isWorkoutReviewQuery(query) &&
        _shell.workoutLogs.isNotEmpty) {
      final WorkoutLog latest = _shell.workoutLogs.first;
      final String feelingCode = latest.feeling ?? recentFeeling ?? '';
      final String feelingAdvice = switch (feelingCode) {
        'tired' => '这次体感偏累，下一次训练我会帮你把每个动作少排 1 组、组间休息多留 15 秒，恢复同样重要。',
        'easy' => '这次体感比较轻松，动作很稳！下次可以保持同样动作，或把次数微调加 1–2 次。',
        'right' => '这次体感刚好，说明负荷与休息节奏很契合你当前状态，下次延续这个节奏就好。',
        _ => '今天稳稳打卡就是很棒的积累，练后记得喝水、补充优质蛋白并让肌群充分休息。',
      };
      return CoachMessage(
        id: 'm-${_nextId++}',
        role: CoachMessageRole.assistant,
        paragraphs: <String>[
          '收到你刚完成的「${latest.sessionTitle}」：计入 ${latest.durationMinutes} 分钟、共完成 ${latest.completedSets} 组，当前连续轻打卡 ${_shell.streakDays} 天。',
          feelingAdvice,
        ],
        bullets: <String>[
          '练后 2 小时内可补充约 ${(profile.weightKg * 0.3).round()} g 优质蛋白与适量碳水',
          '刚练过的肌群已在「蜕变」页进入恢复状态，明天优先轮换其他肌群或做 5 分钟舒缓',
        ],
        sourceLabel: '本地训练记录 · 完赛复盘',
      );
    }

    if (planRequest) {
      final PlanDraft draft = CoachPlanEngine.buildLocalDraft(
        request: query,
        profile: profile,
        completedDays: _shell.weeklySchedule.completedDays,
        recentFeeling: recentFeeling,
      );
      final String feelNote = recentFeeling == 'tired'
          ? '结合你上次偏累的体感，已略微下调组数。'
          : recentFeeling == 'easy'
          ? '上次体感较轻松，可以按自身节奏保持稳定动作质量。'
          : '';
      final String guardNote = profile.limitations.isNotEmpty
          ? '已自动避开与「${profile.limitationSummary}」冲突的动作，且全部动作均适配你的当前器材。'
          : '全部动作均从内置动作库筛选，适配你的当前器材。';
      return CoachMessage(
        id: 'm-${_nextId++}',
        role: CoachMessageRole.assistant,
        paragraphs: <String>[
          '已按你的档案排好本周草案：目标「${profile.goal.label}」、${profile.intensity.label}强度，默认每动作 ${draft.setsPerExercise} 组。',
          '$guardNote$feelNote你可以先点「换动作」或微调组次，确认后再应用到本周排期。',
        ],
        sourceLabel: draft.sourceLabel,
        draft: draft,
      );
    }

    final ExerciseEntry? contextEntry = activeContext == null
        ? null
        : ExerciseCatalog.byId(activeContext.exerciseId);
    final bool refersToContext =
        contextEntry != null &&
        (RegExp(r'这个|它|动作|要领|要点|替代|换一|标准|姿势|能做|可以做|适合').hasMatch(query) ||
            ragHits.isEmpty);
    final ExerciseEntry? targetExercise =
        namedExercise ?? (refersToContext ? contextEntry : null);

    if (targetExercise != null && !CoachGuardrail.isFoodQuery(query)) {
      return _buildExerciseReply(targetExercise, profile);
    }

    // Group recommendation query like "怎么练臀" / "练背动作"
    final MuscleGroup? targetGroup = _matchMuscleGroupIntent(query);
    if (targetGroup != null) {
      final List<ExerciseEntry> picks = CoachPlanEngine.compliantExercisesFor(
        profile,
        muscleGroupId: targetGroup.id,
      ).take(3).toList(growable: false);
      if (picks.isNotEmpty) {
        return CoachMessage(
          id: 'm-${_nextId++}',
          role: CoachMessageRole.assistant,
          paragraphs: <String>[
            '按你现有的器材（${formatEquipmentSummary(profile.equipmentIds)}）与护关节设置，练「${targetGroup.label}」推荐先从这几个合规动作开始：',
          ],
          bullets: picks
              .map(
                (ExerciseEntry e) =>
                    '${e.name}（${e.equipmentSummary} · ${e.difficulty.label} · 建议 ${e.repsSummary}）',
              )
              .toList(growable: false),
          sourceLabel: '本地动作库 · 按个人档案筛选',
        );
      }
    }

    if (ragHits.isNotEmpty) {
      final KnowledgeRetrievalHit primary = ragHits.first;
      return CoachMessage(
        id: 'm-${_nextId++}',
        role: CoachMessageRole.assistant,
        paragraphs: primary.paragraphs,
        bullets: primary.bullets,
        sourceLabel: primary.sourceCitation,
      );
    }

    return CoachMessage(
      id: 'm-${_nextId++}',
      role: CoachMessageRole.assistant,
      paragraphs: <String>[
        '我已同步你的档案（${profile.weightKg.toStringAsFixed(1)} kg · ${profile.limitationSummary}），你可以直接让我帮你排一版本周计划，或问我练后补蛋白、护膝动作与酸痛恢复建议。',
      ],
      sourceLabel: '本地知识库 · 训练助手',
    );
  }

  CoachMessage _buildExerciseReply(
    ExerciseEntry exercise,
    UserProfile profile,
  ) {
    final List<BodyLimitation> conflicts = exercise.conflictingLimitations(
      profile.limitations,
    );
    final bool hasEquip = exercise.isSupportedByEquipment(profile.equipmentIds);
    final ExerciseEntry? alt = CoachPlanEngine.findCompliantSwap(
      currentExerciseId: exercise.id,
      excludeIds: const <String>[],
      profile: profile,
    );

    final List<String> paragraphs = <String>[
      '「${exercise.name}」主练${exercise.muscleGroupLabel}，需要器材：${exercise.equipmentSummary}，难度：${exercise.difficulty.label}。',
    ];
    if (conflicts.isNotEmpty) {
      final String labels = conflicts
          .map((BodyLimitation c) => c.label)
          .join('、');
      paragraphs.add(
        '你档案中记录了「$labels」需要留意，这个动作建议先跳过${alt != null ? '，优先改练同肌群更友好的「${alt.name}」' : ''}。',
      );
    } else if (!hasEquip) {
      paragraphs.add(
        '你目前「我的器材」里暂未勾选 ${exercise.equipmentSummary}${alt != null ? '，可以先用现有器材做「${alt.name}」' : ''}。',
      );
    } else {
      paragraphs.add(
        '${exercise.tip}${alt != null ? ' 如果想换换手感，也可以试试同肌群替代动作「${alt.name}」。' : ''}',
      );
    }

    return CoachMessage(
      id: 'm-${_nextId++}',
      role: CoachMessageRole.assistant,
      paragraphs: paragraphs,
      bullets: exercise.steps,
      sourceLabel: '本地动作库 ·「${exercise.name}」标准要点',
    );
  }

  ExerciseEntry? _findMentionedExercise(String query) {
    for (final ExerciseEntry item in ExerciseCatalog.all) {
      if (query.contains(item.name)) {
        return item;
      }
    }
    return null;
  }

  MuscleGroup? _matchMuscleGroupIntent(String query) {
    if (!RegExp(r'怎么练|如何练|练.*动作|哪些动作|^练').hasMatch(query)) {
      return null;
    }
    for (final MuscleGroup group in kMuscleGroups) {
      if (query.contains(group.label)) {
        return group;
      }
    }
    return null;
  }

  void _trimHistory() {
    if (_messages.length > 30) {
      _messages.removeRange(0, _messages.length - 30);
    }
  }
}
