import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';
import '../exercises/exercise_catalog.dart';
import '../exercises/exercise_models.dart';
import '../plan/weekly_plan_state.dart';
import '../profile/byok_sheet.dart';
import 'coach_controller.dart';
import 'coach_plan_engine.dart';

class CoachPage extends StatefulWidget {
  const CoachPage({
    super.key,
    required this.shellController,
    required this.coachController,
  });

  final ShellController shellController;
  final CoachController coachController;

  @override
  State<CoachPage> createState() => _CoachPageState();
}

class _CoachPageState extends State<CoachPage> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _latestMessageKey = GlobalKey();
  String? _lastSyncedExerciseId;
  int _lastRenderedMessageCount = 0;

  @override
  void initState() {
    super.initState();
    _syncExerciseContextDraft();
    _consumePendingPromptIfAny();
    widget.shellController.addListener(_handleShellChanged);
    widget.coachController.addListener(_handleCoachChanged);
  }

  @override
  void dispose() {
    widget.shellController.removeListener(_handleShellChanged);
    widget.coachController.removeListener(_handleCoachChanged);
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleShellChanged() {
    _syncExerciseContextDraft();
    _consumePendingPromptIfAny();
  }

  void _handleCoachChanged() {
    final int nextCount = widget.coachController.messages.length;
    if (nextCount != _lastRenderedMessageCount) {
      _lastRenderedMessageCount = nextCount;
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToLatest());
    }
  }

  void _syncExerciseContextDraft() {
    final CoachExerciseContext? ctx =
        widget.shellController.coachExerciseContext;
    final String? nextId = ctx?.exerciseId;
    if (nextId != _lastSyncedExerciseId) {
      _lastSyncedExerciseId = nextId;
      if (ctx != null && _inputController.text.trim().isEmpty) {
        _inputController.text = ctx.draftPrompt;
      }
    }
  }

  void _consumePendingPromptIfAny() {
    final String? prompt = widget.shellController.consumePendingCoachPrompt();
    if (prompt != null && prompt.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        unawaited(widget.coachController.sendMessage(prompt));
      });
    }
  }

  void _scrollToLatest() {
    if (!mounted || !_scrollController.hasClients) {
      return;
    }
    final List<CoachMessage> messages = widget.coachController.messages;
    final bool latestHasDraft =
        messages.isNotEmpty && messages.last.draft != null;
    if (latestHasDraft && _latestMessageKey.currentContext != null) {
      unawaited(
        Scrollable.ensureVisible(
          _latestMessageKey.currentContext!,
          alignment: 0.0,
          duration: XzMotion.resolve(context, XzMotion.medium),
          curve: XzMotion.curve,
        ),
      );
      return;
    }
    final double target = _scrollController.position.maxScrollExtent;
    unawaited(
      _scrollController.animateTo(
        target,
        duration: XzMotion.resolve(context, XzMotion.medium),
        curve: XzMotion.curve,
      ),
    );
  }

  void _submitText([String? overrideText]) {
    final String text = (overrideText ?? _inputController.text).trim();
    if (text.isEmpty || widget.coachController.isBusy) {
      return;
    }
    if (overrideText == null) {
      _inputController.clear();
    }
    unawaited(widget.coachController.sendMessage(text));
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        widget.shellController,
        widget.coachController,
      ]),
      builder: (BuildContext context, Widget? child) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme colors = theme.colorScheme;
        final XzColors xzColors = context.xzColors;
        final UserProfile profile = widget.shellController.profile;
        final CoachExerciseContext? exerciseCtx =
            widget.shellController.coachExerciseContext;
        final List<CoachMessage> messages = widget.coachController.messages;
        final String? notice = widget.coachController.statusNotice;

        final bool hasWorkoutLogs =
            widget.shellController.workoutLogs.isNotEmpty;
        final List<_QuickPromptChipData> quickPrompts = exerciseCtx != null
            ? const <_QuickPromptChipData>[
                _QuickPromptChipData(
                  semanticsId: 'coach-quick-ctx-cues',
                  label: '动作要点是什么',
                ),
                _QuickPromptChipData(
                  semanticsId: 'coach-quick-ctx-fit',
                  label: '我适合做这个吗',
                ),
                _QuickPromptChipData(
                  semanticsId: 'coach-quick-ctx-alt',
                  label: '有没有替代动作',
                ),
              ]
            : <_QuickPromptChipData>[
                const _QuickPromptChipData(
                  semanticsId: 'coach-quick-plan',
                  label: '排一版本周计划',
                ),
                const _QuickPromptChipData(
                  semanticsId: 'coach-quick-protein',
                  label: '练后怎么补蛋白',
                ),
                const _QuickPromptChipData(
                  semanticsId: 'coach-quick-stock',
                  label: '帮我看看股票',
                ),
                if (hasWorkoutLogs)
                  const _QuickPromptChipData(
                    semanticsId: 'coach-quick-review',
                    label: '复盘刚才的训练',
                  ),
              ];

        final bool isRemoteReady =
            widget.shellController.byokConfig.isReadyForRemote;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.fromLTRB(
                XzSpacing.sp5,
                XzSpacing.sp2,
                XzSpacing.sp5,
                XzSpacing.sp3,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(
                  bottom: BorderSide(color: colors.outlineVariant),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Semantics(
                          identifier: 'page-title-coach',
                          header: true,
                          container: true,
                          child: Text(
                            'AI 私教',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontSize: 22,
                            ),
                          ),
                        ),
                      ),
                      Semantics(
                        identifier: 'coach-mode-badge',
                        button: true,
                        container: true,
                        child: InkWell(
                          onTap: () => showByokConfigSheet(
                            context,
                            controller: widget.shellController,
                          ),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isRemoteReady
                                  ? xzColors.primarySoft
                                  : colors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  isRemoteReady
                                      ? Icons.vpn_key_outlined
                                      : Icons.menu_book_outlined,
                                  size: 14,
                                  color: isRemoteReady
                                      ? xzColors.onPrimarySoft
                                      : colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  widget
                                      .shellController
                                      .byokConfig
                                      .modeBadgeLabel,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: isRemoteReady
                                        ? xzColors.onPrimarySoft
                                        : colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XzSpacing.sp2),
                  Semantics(
                    identifier: 'coach-profile-shield',
                    button: true,
                    label: '已同步档案，点按前往修改',
                    container: true,
                    child: InkWell(
                      onTap: () =>
                          widget.shellController.selectTab(AppTab.profile),
                      borderRadius: BorderRadius.circular(XzRadius.sm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: XzSpacing.sp3,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainer,
                          borderRadius: BorderRadius.circular(XzRadius.sm),
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.shield_outlined,
                              size: 18,
                              color: colors.tertiary,
                            ),
                            const SizedBox(width: XzSpacing.sp2),
                            Expanded(
                              child: Text(
                                '${profile.weightKg.toStringAsFixed(1)} kg · ${profile.limitations.isEmpty ? '无身体限制' : '留意${profile.limitationSummary}'} · 器材：${formatEquipmentSummary(profile.equipmentIds)}',
                                style: theme.textTheme.bodySmall,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: colors.outline,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Semantics(
                    identifier: 'coach-privacy-boundary-hint',
                    container: true,
                    child: Row(
                      children: <Widget>[
                        Icon(
                          isRemoteReady
                              ? Icons.cloud_done_outlined
                              : Icons.lock_outline_rounded,
                          size: 13,
                          color: isRemoteReady
                              ? colors.primary
                              : colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            isRemoteReady
                                ? '远端 BYOK 已开启：提问将携带同步档案与最近训练摘要（仅直连 HTTPS 接口）'
                                : '当前为本地兜底：档案与训练记录仅留本机，零外部请求；点右上角可配置或清除 BYOK',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11.5,
                              color: isRemoteReady
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (notice != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  XzSpacing.sp5,
                  XzSpacing.sp2,
                  XzSpacing.sp5,
                  0,
                ),
                child: Semantics(
                  identifier: 'coach-status-notice',
                  container: true,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: XzSpacing.sp3,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: colors.inverseSurface,
                      borderRadius: BorderRadius.circular(XzRadius.md),
                    ),
                    child: Text(
                      notice,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onInverseSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: Semantics(
                identifier: 'coach-chat-list',
                container: true,
                explicitChildNodes: true,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(
                    XzSpacing.sp5,
                    XzSpacing.sp4,
                    XzSpacing.sp5,
                    XzSpacing.sp4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _AssistantMessageBubble(
                        semanticsId: 'coach-welcome-bubble',
                        message: CoachMessage(
                          id: 'welcome',
                          role: CoachMessageRole.assistant,
                          paragraphs: <String>[
                            '早安，${profile.nickname}。你的身体档案与护关节偏好我记着了。',
                            '想让我为你排一版本周计划，还是先聊聊练后营养、护关节与恢复？',
                          ],
                        ),
                        profile: profile,
                        recentFeeling:
                            widget.shellController.weeklySchedule.recentFeeling,
                        onSwapExercise: null,
                        onAdjustSets: null,
                        onAdjustReps: null,
                        onApplyDraft: null,
                        onGoToday: () =>
                            widget.shellController.selectTab(AppTab.today),
                      ),
                      for (int i = 0; i < messages.length; i += 1) ...<Widget>[
                        const SizedBox(height: XzSpacing.sp3),
                        KeyedSubtree(
                          key: i == messages.length - 1
                              ? _latestMessageKey
                              : ValueKey<String>(messages[i].id),
                          child: messages[i].role == CoachMessageRole.user
                              ? _UserMessageBubble(message: messages[i])
                              : _AssistantMessageBubble(
                                  semanticsId: messages[i].isGuardrail
                                      ? 'coach-msg-guard'
                                      : 'coach-msg-ai',
                                  message: messages[i],
                                  profile: profile,
                                  recentFeeling: widget
                                      .shellController
                                      .weeklySchedule
                                      .recentFeeling,
                                  onSwapExercise: messages[i].draft == null
                                      ? null
                                      : (int dayIdx, int exIdx) => widget
                                            .coachController
                                            .swapDraftExercise(
                                              messageId: messages[i].id,
                                              dayIndexInDraft: dayIdx,
                                              exerciseIndexInDay: exIdx,
                                            ),
                                  onAdjustSets: messages[i].draft == null
                                      ? null
                                      : (int delta) => widget.coachController
                                            .adjustDraftSets(
                                              messageId: messages[i].id,
                                              delta: delta,
                                            ),
                                  onAdjustReps: messages[i].draft == null
                                      ? null
                                      : (int dayIdx, int exIdx, int delta) =>
                                            widget.coachController
                                                .adjustDraftExerciseReps(
                                                  messageId: messages[i].id,
                                                  dayIndexInDraft: dayIdx,
                                                  exerciseIndexInDay: exIdx,
                                                  delta: delta,
                                                ),
                                  onApplyDraft: messages[i].draft == null
                                      ? null
                                      : () => widget.coachController.applyDraft(
                                          messages[i].id,
                                        ),
                                  onGoToday: () => widget.shellController
                                      .selectTab(AppTab.today),
                                ),
                        ),
                      ],
                      if (widget.coachController.isBusy) ...<Widget>[
                        const SizedBox(height: XzSpacing.sp3),
                        Row(
                          children: <Widget>[
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.primaryContainer,
                              ),
                              child: Icon(
                                Icons.auto_awesome_rounded,
                                size: 15,
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text('私教正在整理建议…', style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                XzSpacing.sp4,
                XzSpacing.sp2,
                XzSpacing.sp4,
                92 + bottomInset,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.outlineVariant)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: quickPrompts.map((_QuickPromptChipData chip) {
                        return Padding(
                          padding: const EdgeInsets.only(right: XzSpacing.sp2),
                          child: Semantics(
                            identifier: chip.semanticsId,
                            button: true,
                            container: true,
                            child: ActionChip(
                              label: Text(chip.label),
                              onPressed: () => _submitText(chip.label),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  if (exerciseCtx != null) ...<Widget>[
                    const SizedBox(height: XzSpacing.sp2),
                    _CoachExerciseContextBanner(
                      contextItem: exerciseCtx,
                      onClear: () {
                        widget.shellController.clearCoachExerciseContext();
                        if (_inputController.text.trim() ==
                            exerciseCtx.draftPrompt) {
                          _inputController.clear();
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: XzSpacing.sp2),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Semantics(
                          identifier: 'coach-chat-input',
                          container: true,
                          child: TextField(
                            controller: _inputController,
                            maxLength: 200,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _submitText(),
                            decoration: InputDecoration(
                              hintText: '问训练、营养、护关节或恢复',
                              counterText: '',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: BorderSide(color: colors.outline),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: BorderSide(
                                  color: colors.outlineVariant,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: BorderSide(
                                  color: colors.primary,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: XzSpacing.sp2),
                      Semantics(
                        identifier: 'coach-chat-send',
                        button: true,
                        label: '发送',
                        container: true,
                        child: SizedBox(
                          width: 46,
                          height: 46,
                          child: FilledButton(
                            onPressed: widget.coachController.isBusy
                                ? null
                                : () => _submitText(),
                            style: FilledButton.styleFrom(
                              padding: EdgeInsets.zero,
                              shape: const CircleBorder(),
                              minimumSize: const Size(46, 46),
                            ),
                            child: const Icon(
                              Icons.arrow_upward_rounded,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _QuickPromptChipData {
  const _QuickPromptChipData({required this.semanticsId, required this.label});

  final String semanticsId;
  final String label;
}

class _UserMessageBubble extends StatelessWidget {
  const _UserMessageBubble({required this.message});

  final CoachMessage message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final XzColors xzColors = context.xzColors;

    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 292),
        child: Semantics(
          identifier: 'coach-msg-user',
          container: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: xzColors.primarySoft,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (message.aboutExerciseName != null &&
                    message.aboutExerciseName!.isNotEmpty) ...<Widget>[
                  Text(
                    '关于「${message.aboutExerciseName}」',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: xzColors.onPrimarySoft.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  message.paragraphs.join('\n'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: xzColors.onPrimarySoft,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AssistantMessageBubble extends StatelessWidget {
  const _AssistantMessageBubble({
    required this.semanticsId,
    required this.message,
    required this.profile,
    required this.recentFeeling,
    required this.onSwapExercise,
    required this.onAdjustSets,
    required this.onAdjustReps,
    required this.onApplyDraft,
    required this.onGoToday,
  });

  final String semanticsId;
  final CoachMessage message;
  final UserProfile profile;
  final String? recentFeeling;
  final void Function(int dayIdx, int exIdx)? onSwapExercise;
  final void Function(int delta)? onAdjustSets;
  final void Function(int dayIdx, int exIdx, int delta)? onAdjustReps;
  final VoidCallback? onApplyDraft;
  final VoidCallback onGoToday;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;

    return Semantics(
      identifier: semanticsId,
      container: true,
      explicitChildNodes: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: message.isGuardrail
                  ? xzColors.secondarySoft
                  : colors.primaryContainer,
            ),
            child: Icon(
              message.isGuardrail
                  ? Icons.shield_outlined
                  : Icons.auto_awesome_rounded,
              size: 15,
              color: message.isGuardrail
                  ? xzColors.onSecondarySoft
                  : colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(XzSpacing.sp3),
              decoration: BoxDecoration(
                color: xzColors.card,
                borderRadius: BorderRadius.circular(XzRadius.lg),
                boxShadow: context.xzShadows.level1,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (
                    int i = 0;
                    i < message.paragraphs.length;
                    i += 1
                  ) ...<Widget>[
                    if (i > 0) const SizedBox(height: 6),
                    Text(
                      message.paragraphs[i],
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                  if (message.bullets.isNotEmpty) ...<Widget>[
                    const SizedBox(height: XzSpacing.sp2),
                    for (final String bullet in message.bullets)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.only(top: 7),
                              child: Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                bullet,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (message.draft != null) ...<Widget>[
                    const SizedBox(height: XzSpacing.sp3),
                    _PlanDraftCard(
                      draft: message.draft!,
                      profile: profile,
                      recentFeeling: recentFeeling,
                      onSwapExercise: onSwapExercise,
                      onAdjustSets: onAdjustSets,
                      onAdjustReps: onAdjustReps,
                      onApplyDraft: onApplyDraft,
                      onGoToday: onGoToday,
                    ),
                  ],
                  if (message.sourceLabel != null &&
                      message.sourceLabel!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: XzSpacing.sp2),
                    Semantics(
                      identifier: 'coach-msg-source',
                      container: true,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(
                              message.isGuardrail
                                  ? Icons.verified_user_outlined
                                  : Icons.menu_book_outlined,
                              size: 13,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              message.sourceLabel!,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanDraftCard extends StatelessWidget {
  const _PlanDraftCard({
    required this.draft,
    required this.profile,
    required this.recentFeeling,
    required this.onSwapExercise,
    required this.onAdjustSets,
    required this.onAdjustReps,
    required this.onApplyDraft,
    required this.onGoToday,
  });

  final PlanDraft draft;
  final UserProfile profile;
  final String? recentFeeling;
  final void Function(int dayIdx, int exIdx)? onSwapExercise;
  final void Function(int delta)? onAdjustSets;
  final void Function(int dayIdx, int exIdx, int delta)? onAdjustReps;
  final VoidCallback? onApplyDraft;
  final VoidCallback onGoToday;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;

    return Semantics(
      identifier: 'coach-draft-card',
      container: true,
      explicitChildNodes: true,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(XzRadius.lg),
          border: Border.all(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: xzColors.secondarySoft,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '本周计划草案',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: xzColors.onSecondarySoft,
                    ),
                  ),
                  Text(
                    '${draft.days.length} 练 · ${draft.applied ? '已应用' : '待你确认'}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: xzColors.onSecondarySoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (!draft.applied)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: colors.outlineVariant),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '每动作组数',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    _MiniStepButton(
                      semanticsId: 'coach-draft-sets-minus',
                      label: '减少组数',
                      icon: Icons.remove_rounded,
                      onPressed: draft.setsPerExercise > 2
                          ? () => onAdjustSets?.call(-1)
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Semantics(
                        identifier: 'coach-draft-sets-value',
                        container: true,
                        child: Text(
                          '${draft.setsPerExercise} 组',
                          style: xzTabular(theme.textTheme.labelLarge)
                              .copyWith(color: colors.primary),
                        ),
                      ),
                    ),
                    _MiniStepButton(
                      semanticsId: 'coach-draft-sets-plus',
                      label: '增加组数',
                      icon: Icons.add_rounded,
                      onPressed: draft.setsPerExercise < 5
                          ? () => onAdjustSets?.call(1)
                          : null,
                    ),
                  ],
                ),
              ),
            for (int di = 0; di < draft.days.length; di += 1) ...<Widget>[
              if (di > 0) const Divider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          '周${kWeekDayLabels[draft.days[di].dayIndex]} · ${draft.days[di].title}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '约 ${estimateSessionMinutes(exerciseCount: draft.days[di].exercises.length, setsPerExercise: draft.setsPerExercise, intensity: profile.intensity, recentFeeling: recentFeeling)} 分钟',
                          style: xzTabular(theme.textTheme.bodySmall),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (
                      int ei = 0;
                      ei < draft.days[di].exercises.length;
                      ei += 1
                    )
                      _DraftExerciseRow(
                        dayIndexInDraft: di,
                        exerciseIndexInDay: ei,
                        slot: draft.days[di].exercises[ei],
                        sets: draft.setsPerExercise,
                        applied: draft.applied,
                        onSwap: onSwapExercise == null
                            ? null
                            : () => onSwapExercise!(di, ei),
                        onAdjustReps: onAdjustReps == null
                            ? null
                            : (int delta) => onAdjustReps!(di, ei, delta),
                      ),
                  ],
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              child: draft.applied
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Semantics(
                          identifier: 'coach-draft-applied-badge',
                          container: true,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 16,
                                  color: colors.secondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '已应用到本周排期',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colors.secondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Semantics(
                          identifier: 'coach-draft-go-today-button',
                          button: true,
                          container: true,
                          child: FilledButton.tonal(
                            onPressed: onGoToday,
                            style: FilledButton.styleFrom(
                              backgroundColor: colors.surfaceContainerHigh,
                              foregroundColor: colors.onSurface,
                            ),
                            child: const Text('去今日查看'),
                          ),
                        ),
                      ],
                    )
                  : Semantics(
                      identifier: 'coach-draft-apply-button',
                      button: true,
                      container: true,
                      child: FilledButton(
                        onPressed: onApplyDraft,
                        child: const Text('确认并应用到周计划'),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraftExerciseRow extends StatelessWidget {
  const _DraftExerciseRow({
    required this.dayIndexInDraft,
    required this.exerciseIndexInDay,
    required this.slot,
    required this.sets,
    required this.applied,
    required this.onSwap,
    required this.onAdjustReps,
  });

  final int dayIndexInDraft;
  final int exerciseIndexInDay;
  final DraftExerciseSlot slot;
  final int sets;
  final bool applied;
  final VoidCallback? onSwap;
  final ValueChanged<int>? onAdjustReps;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final ExerciseEntry? entry = ExerciseCatalog.byId(slot.exerciseId);
    final String name = entry?.name ?? slot.exerciseId;
    final String unit = entry?.unit ?? '次';
    final String equip = entry?.equipmentSummary ?? '徒手';
    final String muscle = entry?.muscleGroupLabel ?? '';
    final int step = entry?.exerciseType == ExerciseCategoryType.timed ? 5 : 2;

    return Semantics(
      identifier: 'coach-draft-ex-$dayIndexInDraft-$exerciseIndexInDay',
      container: true,
      explicitChildNodes: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '$sets 组 × ${slot.reps} $unit · $muscle · $equip',
                    style: xzTabular(theme.textTheme.bodySmall),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (!applied) ...<Widget>[
              _MiniStepButton(
                semanticsId:
                    'coach-draft-reps-minus-$dayIndexInDraft-$exerciseIndexInDay',
                label: '减少$name次数',
                icon: Icons.remove_rounded,
                onPressed: slot.reps > 4
                    ? () => onAdjustReps?.call(-step)
                    : null,
              ),
              const SizedBox(width: 4),
              _MiniStepButton(
                semanticsId:
                    'coach-draft-reps-plus-$dayIndexInDraft-$exerciseIndexInDay',
                label: '增加$name次数',
                icon: Icons.add_rounded,
                onPressed: slot.reps < 60
                    ? () => onAdjustReps?.call(step)
                    : null,
              ),
              const SizedBox(width: 4),
              Semantics(
                identifier:
                    'coach-draft-swap-$dayIndexInDraft-$exerciseIndexInDay',
                button: true,
                label: '换动作：$name',
                container: true,
                child: InkWell(
                  onTap: onSwap,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.swap_horiz_rounded,
                          size: 16,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '换动作',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniStepButton extends StatelessWidget {
  const _MiniStepButton({
    required this.semanticsId,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String semanticsId;
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool enabled = onPressed != null;

    return Semantics(
      identifier: semanticsId,
      button: true,
      label: label,
      container: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: enabled
                ? colors.surfaceContainerHigh
                : colors.surfaceContainer,
          ),
          child: Icon(
            icon,
            size: 14,
            color: enabled ? colors.onSurface : colors.outline,
          ),
        ),
      ),
    );
  }
}

class _CoachExerciseContextBanner extends StatelessWidget {
  const _CoachExerciseContextBanner({
    required this.contextItem,
    required this.onClear,
  });

  final CoachExerciseContext contextItem;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;

    return Semantics(
      identifier: 'coach-context-banner',
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
        decoration: BoxDecoration(
          color: colors.tertiaryContainer,
          borderRadius: BorderRadius.circular(XzRadius.sm),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: colors.onTertiaryContainer,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Semantics(
                    identifier: 'coach-context-title',
                    container: true,
                    child: Text(
                      '正在问：${contextItem.exerciseName}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onTertiaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Semantics(
                  identifier: 'coach-context-clear',
                  button: true,
                  label: '移除动作上下文',
                  container: true,
                  child: IconButton(
                    onPressed: onClear,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: colors.onTertiaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: xzColors.card,
                borderRadius: BorderRadius.circular(XzRadius.xs),
              ),
              child: Text(
                '预设提问：${contextItem.draftPrompt}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
