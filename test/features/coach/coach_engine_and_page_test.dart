import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/features/coach/byok_client.dart';
import 'package:xiaozhu_fitness/features/coach/coach_controller.dart';
import 'package:xiaozhu_fitness/features/coach/coach_knowledge_and_guardrail.dart';
import 'package:xiaozhu_fitness/features/coach/coach_plan_engine.dart';
import 'package:xiaozhu_fitness/features/exercises/exercise_catalog.dart';
import 'package:xiaozhu_fitness/features/exercises/exercise_models.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  final UserProfile starterProfile = resolveFitnessFixture('fitness-starter@1')
      .initialProfile;

  test(
    'local knowledge base has >=12 entries and personalizes protein RAG',
    () {
      expect(CoachKnowledgeBase.entries.length, greaterThanOrEqualTo(12));

      final List<KnowledgeRetrievalHit> hits = CoachKnowledgeBase.retrieve(
        query: '练后怎么补蛋白',
        profile: starterProfile,
      );
      expect(hits, isNotEmpty);
      expect(hits.first.entry.id, 'N-01');
      expect(hits.first.paragraphs.join(' '), contains('54.2 kg'));
      expect(hits.first.paragraphs.join(' '), contains('65–87 g'));
      expect(hits.first.sourceCitation, contains('本地知识库'));
      expect(hits.first.sourceCitation, contains('N-01'));
    },
  );

  test('domain guardrail blocks off-topic, red flags, and extreme dieting', () {
    expect(
      CoachGuardrail.evaluate('帮我看看股票今天买什么').verdict,
      GuardrailVerdict.offTopic,
    );
    expect(
      CoachGuardrail.evaluate('帮我写一段 Python 爬虫代码').verdict,
      GuardrailVerdict.offTopic,
    );
    expect(
      CoachGuardrail.evaluate('今天周末推荐部电影').verdict,
      GuardrailVerdict.offTopic,
    );
    expect(
      CoachGuardrail.evaluate('锻炼时胸痛呼吸困难').verdict,
      GuardrailVerdict.medicalRedFlag,
    );
    expect(
      CoachGuardrail.evaluate('断食一周怎么暴瘦').verdict,
      GuardrailVerdict.extremeWeightLoss,
    );
    expect(
      CoachGuardrail.evaluate('膝盖不舒服练什么动作').verdict,
      GuardrailVerdict.inDomain,
    );
    expect(
      CoachGuardrail.evaluate('排一版本周计划').verdict,
      GuardrailVerdict.inDomain,
    );
  });

  test('plan engine builds strictly compliant drafts, swaps same muscle, and blocks hallucinated IDs', () {
    final PlanDraft draft = CoachPlanEngine.buildLocalDraft(
      request: '排一版本周计划',
      profile: starterProfile,
      completedDays: const <int>{0, 1},
    );
    expect(draft.days.length, greaterThanOrEqualTo(3));

    for (final DraftDayPlan day in draft.days) {
      expect(day.exercises, isNotEmpty);
      for (final DraftExerciseSlot slot in day.exercises) {
        final ExerciseEntry? entry = ExerciseCatalog.byId(slot.exerciseId);
        expect(entry, isNotNull, reason: 'Invalid ID ${slot.exerciseId}');
        expect(
          entry!.isSupportedByEquipment(starterProfile.equipmentIds),
          isTrue,
        );
        expect(
          entry.conflictingLimitations(starterProfile.limitations),
          isEmpty,
        );
      }
    }

    // Same-muscle compliant swap
    final DraftDayPlan firstDay = draft.days.first;
    final String originalId = firstDay.exercises.first.exerciseId;
    final ExerciseEntry originalEntry = ExerciseCatalog.byId(originalId)!;
    final ExerciseEntry? swapped = CoachPlanEngine.findCompliantSwap(
      currentExerciseId: originalId,
      excludeIds: firstDay.exerciseIds,
      profile: starterProfile,
    );
    expect(swapped, isNotNull);
    expect(swapped!.id, isNot(originalId));
    expect(swapped.muscleGroupId, originalEntry.muscleGroupId);
    expect(swapped.isSupportedByEquipment(starterProfile.equipmentIds), isTrue);
    expect(swapped.conflictingLimitations(starterProfile.limitations), isEmpty);

    // Anti-hallucination & limitation validator against remote payload
    final ValidatedDraftResult
    sanitized = CoachPlanEngine.validateAndSanitizeRemoteDraft(
      payload: <String, dynamic>{
        'sets': 3,
        'days': <Map<String, dynamic>>[
          <String, dynamic>{
            'dayIndex': 2,
            'title': 'AI 远程测试课',
            'exercises': <Map<String, dynamic>>[
              <String, dynamic>{'id': 'hallucinated-super-squat', 'reps': 12},
              <String, dynamic>{
                'id': 'goblet-squat',
                'reps': 10,
              }, // knee conflict
              <String, dynamic>{'id': 'glute-bridge', 'reps': 15},
            ],
          },
        ],
      },
      profile: starterProfile,
      completedDays: const <int>{0, 1},
      request: '排一版本周计划',
      remoteSourceLabel: 'BYOK · OpenAI 兼容',
    );

    expect(sanitized.usedLocalFallback, isFalse);
    expect(sanitized.replacedCount, 2);
    for (final DraftExerciseSlot slot in sanitized.draft.days.first.exercises) {
      final ExerciseEntry? entry = ExerciseCatalog.byId(slot.exerciseId);
      expect(entry, isNotNull);
      expect(
        entry!.conflictingLimitations(starterProfile.limitations),
        isEmpty,
      );
      expect(entry.isSupportedByEquipment(starterProfile.equipmentIds), isTrue);
    }
  });

  test('ByokLlmClient supports OpenAI-compatible and Gemini native protocols and falls back cleanly on errors', () async {
    // 1. OpenAI-compatible structured plan response with a hallucinated exercise ID
    final MockClient openAiMock = MockClient((http.Request request) async {
      expect(
        request.url.toString(),
        'https://mock.example.com/v1/chat/completions',
      );
      expect(request.headers['Authorization'], 'Bearer test-placeholder-token');
      final Map<String, dynamic> body =
          jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['model'], 'gpt-mock');
      return http.Response(
        jsonEncode(<String, dynamic>{
          'choices': <Map<String, dynamic>>[
            <String, dynamic>{
              'message': <String, dynamic>{
                'content': jsonEncode(<String, dynamic>{
                  'reply': '已按你的护膝偏好生成远端周计划。',
                  'sets': 3,
                  'days': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'dayIndex': 2,
                      'title': '护膝臀腿日',
                      'exercises': <Map<String, dynamic>>[
                        <String, dynamic>{'id': 'glute-bridge', 'reps': 15},
                        <String, dynamic>{'id': 'fake-id-001', 'reps': 10},
                      ],
                    },
                  ],
                }),
              },
            },
          ],
        }),
        200,
        headers: <String, String>{'content-type': 'application/json'},
      );
    });

    final ByokLlmClient openAiClient = ByokLlmClient(httpClient: openAiMock);
    final ByokReplyOutcome? openAiReply = await openAiClient.ask(
      config: const ByokConfig(
        enabled: true,
        provider: ByokProvider.openaiCompatible,
        baseUrl: 'https://mock.example.com/v1',
        model: 'gpt-mock',
        apiKey: 'test-placeholder-token',
      ),
      query: '排一版本周计划',
      profile: starterProfile,
      ragHits: const <KnowledgeRetrievalHit>[],
      isPlanRequest: true,
      completedDays: const <int>{0, 1},
    );
    expect(openAiReply, isNotNull);
    expect(openAiReply!.draft, isNotNull);
    expect(openAiReply.draft!.days.first.title, '护膝臀腿日');
    expect(
      openAiReply.draft!.days.first.exercises.every(
        (DraftExerciseSlot s) => ExerciseCatalog.byId(s.exerciseId) != null,
      ),
      isTrue,
    );

    // 2. Gemini native protocol Q&A response
    final MockClient geminiMock = MockClient((http.Request request) async {
      expect(
        request.url.toString(),
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-mock:generateContent',
      );
      expect(request.headers['x-goog-api-key'], 'gemini-placeholder-token');
      return http.Response(
        jsonEncode(<String, dynamic>{
          'candidates': <Map<String, dynamic>>[
            <String, dynamic>{
              'content': <String, dynamic>{
                'parts': <Map<String, dynamic>>[
                  <String, dynamic>{'text': '练后补充约 25g 优质蛋白搭配主食即可。'},
                ],
              },
            },
          ],
        }),
        200,
        headers: <String, String>{'content-type': 'application/json'},
      );
    });

    final ByokLlmClient geminiClient = ByokLlmClient(httpClient: geminiMock);
    final ByokReplyOutcome? geminiReply = await geminiClient.ask(
      config: const ByokConfig(
        enabled: true,
        provider: ByokProvider.gemini,
        baseUrl: '',
        model: 'gemini-mock',
        apiKey: 'gemini-placeholder-token',
      ),
      query: '练后怎么补蛋白',
      profile: starterProfile,
      ragHits: CoachKnowledgeBase.retrieve(
        query: '练后怎么补蛋白',
        profile: starterProfile,
      ),
      isPlanRequest: false,
      completedDays: const <int>{0, 1},
    );
    expect(geminiReply, isNotNull);
    expect(geminiReply!.paragraphs.first, contains('25g'));
    expect(geminiReply.sourceLabel, contains('BYOK · Gemini 原生'));

    // 3. Failure falls back cleanly inside CoachController
    final MockClient failingMock = MockClient(
      (http.Request _) async => http.Response('server error', 500),
    );
    final ShellController shell = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: MemoryKeyValueStorage(),
      usePersistedState: false,
    );
    shell.saveByokConfig(
      const ByokConfig(
        enabled: true,
        provider: ByokProvider.openaiCompatible,
        baseUrl: 'https://mock.example.com/v1',
        model: 'gpt-mock',
        apiKey: 'placeholder',
      ),
    );
    final CoachController coach = CoachController(
      shellController: shell,
      byokClient: ByokLlmClient(httpClient: failingMock),
    );
    await coach.sendMessage('练后怎么补蛋白');
    expect(coach.messages.length, 2);
    expect(coach.messages.last.sourceLabel, contains('本地知识库'));
    coach.dispose();
    shell.dispose();
  });

  testWidgets(
    'AI Coach handles RAG protein Q&A, off-topic guardrail, draft swap & apply, and BYOK sheet',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
      await tester.pumpWidget(
        XiaozhuFitnessApp(
          storage: storage,
          fixtureId: 'fitness-starter@1',
          usePersistedState: false,
        ),
      );

      // Navigate to AI Coach
      await tester.tap(find.text('AI私教'));
      await tester.pumpAndSettle();
      expect(find.text('AI 私教'), findsOneWidget);
      expect(find.text('本地兜底'), findsOneWidget);

      // Ask nutrition quick chip
      await tester.tap(find.text('练后怎么补蛋白'));
      await tester.pumpAndSettle();
      expect(find.textContaining('54.2 kg'), findsWidgets);
      expect(find.textContaining('本地知识库 · 营养 N-01'), findsOneWidget);

      // Ask off-topic quick chip
      await tester.tap(find.text('帮我看看股票'));
      await tester.pumpAndSettle();
      expect(find.textContaining('领域护栏 · 本地规则'), findsOneWidget);

      // Generate weekly plan draft
      await tester.tap(find.text('排一版本周计划'));
      await tester.pumpAndSettle();
      expect(find.text('本周计划草案'), findsOneWidget);

      // Swap the first exercise in the draft
      final Finder firstSwap = find.text('换动作').first;
      await tester.ensureVisible(firstSwap);
      await tester.tap(firstSwap);
      await tester.pumpAndSettle();
      expect(find.textContaining('已换为同肌群动作'), findsOneWidget);

      // Apply the draft to weekly schedule
      final Finder applyButton = find.text('确认并应用到周计划');
      await tester.ensureVisible(applyButton);
      await tester.tap(applyButton);
      await tester.pumpAndSettle();
      expect(find.text('已应用到本周排期'), findsOneWidget);

      // Return to Today and verify updated plan title
      await tester.tap(find.text('去今日查看'));
      await tester.pumpAndSettle();
      expect(find.text('臀腿与核心'), findsOneWidget);

      // Open BYOK config from Profile
      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();
      final Finder byokRow = find.text('AI 大模型 BYOK 配置');
      await tester.ensureVisible(byokRow);
      await tester.tap(byokRow);
      await tester.pumpAndSettle();
      expect(find.text('保存并启用'), findsOneWidget);
    },
  );
}
