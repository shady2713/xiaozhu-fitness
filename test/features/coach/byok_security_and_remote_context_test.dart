import 'dart:convert';
import 'dart:io';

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
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  final FitnessShellFixture starterFixture = resolveFitnessFixture(
    'fitness-starter@1',
  );
  final UserProfile starterProfile = starterFixture.initialProfile;

  test('Android main AndroidManifest.xml declares INTERNET permission for release builds', () {
    final File manifest = File('android/app/src/main/AndroidManifest.xml');
    expect(manifest.existsSync(), isTrue);
    final String content = manifest.readAsStringSync();
    expect(
      content,
      contains('<uses-permission android:name="android.permission.INTERNET"/>'),
    );
  });

  test('ByokConfig isolates per-protocol endpoints/models and ShellController wipes stored credentials', () async {
    const ByokConfig initial = ByokConfig(
      enabled: true,
      provider: ByokProvider.openaiCompatible,
      baseUrl: 'https://api.deepseek.com/v1',
      model: 'deepseek-chat',
      apiKey: 'sk-test-placeholder-key',
    );

    final ByokConfig switchedToGemini = initial.switchProvider(
      ByokProvider.gemini,
    );
    expect(switchedToGemini.provider, ByokProvider.gemini);
    expect(switchedToGemini.baseUrl, ByokProvider.gemini.defaultBaseUrl);
    expect(switchedToGemini.model, ByokProvider.gemini.defaultModel);
    expect(switchedToGemini.baseUrl, isNot(contains('deepseek')));

    final ByokConfig switchedBack = switchedToGemini.switchProvider(
      ByokProvider.openaiCompatible,
    );
    expect(switchedBack.provider, ByokProvider.openaiCompatible);
    expect(switchedBack.baseUrl, 'https://api.deepseek.com/v1');
    expect(switchedBack.model, 'deepseek-chat');

    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final ShellController shell = ShellController(
      fixture: starterFixture,
      storage: storage,
      usePersistedState: true,
    );
    shell.saveByokConfig(switchedToGemini);
    await Future<void>.delayed(Duration.zero);

    final ShellController reloaded = ShellController(
      fixture: starterFixture,
      storage: storage,
      usePersistedState: true,
    );
    expect(reloaded.byokConfig.provider, ByokProvider.gemini);
    expect(
      reloaded.byokConfig
          .savedProfileFor(ByokProvider.openaiCompatible)
          ?.baseUrl,
      'https://api.deepseek.com/v1',
    );
    expect(
      reloaded.byokConfig.savedProfileFor(ByokProvider.openaiCompatible)?.model,
      'deepseek-chat',
    );
    expect(
      reloaded.byokConfig.savedProfileFor(ByokProvider.gemini)?.baseUrl,
      ByokProvider.gemini.defaultBaseUrl,
    );

    reloaded.clearByokCredentials();
    await Future<void>.delayed(Duration.zero);

    expect(reloaded.byokConfig.enabled, isFalse);
    expect(reloaded.byokConfig.apiKey, isEmpty);
    expect(reloaded.byokConfig.baseUrl, isEmpty);
    expect(reloaded.byokConfig.model, isEmpty);
    expect(reloaded.byokConfig.providerProfiles, isEmpty);
    expect(storage.getJson('byok.v1.${starterFixture.id}'), isNull);

    final ShellController afterClear = ShellController(
      fixture: starterFixture,
      storage: storage,
      usePersistedState: true,
    );
    expect(afterClear.byokConfig.isReadyForRemote, isFalse);
    expect(afterClear.byokConfig.apiKey, isEmpty);

    shell.dispose();
    reloaded.dispose();
    afterClear.dispose();
  });

  test('BYOK enforces HTTPS endpoints and allows only localhost/127.0.0.1 for plaintext HTTP', () async {
    expect(
      ByokConfig.validateBaseUrl(
        'https://api.openai.com/v1',
        provider: ByokProvider.openaiCompatible,
      ),
      isNull,
    );
    expect(
      ByokConfig.validateBaseUrl(
        'http://localhost:11434/v1',
        provider: ByokProvider.openaiCompatible,
      ),
      isNull,
    );
    expect(
      ByokConfig.validateBaseUrl(
        'http://127.0.0.1:8080/v1',
        provider: ByokProvider.openaiCompatible,
      ),
      isNull,
    );
    expect(
      ByokConfig.validateBaseUrl('', provider: ByokProvider.gemini),
      isNull,
    );

    final String? insecureOpenAiError = ByokConfig.validateBaseUrl(
      'http://insecure.example.com/v1',
      provider: ByokProvider.openaiCompatible,
    );
    expect(insecureOpenAiError, isNotNull);
    expect(insecureOpenAiError, contains('http://'));

    final String? insecureGeminiError = ByokConfig.validateBaseUrl(
      'http://evil.example.com/v1beta',
      provider: ByokProvider.gemini,
    );
    expect(insecureGeminiError, isNotNull);

    int callCount = 0;
    final MockClient blockingMock = MockClient((http.Request request) async {
      callCount += 1;
      return http.Response(
        jsonEncode(<String, dynamic>{
          'choices': <Map<String, dynamic>>[
            <String, dynamic>{
              'message': <String, dynamic>{'content': 'ok'},
            },
          ],
        }),
        200,
      );
    });
    final ByokLlmClient client = ByokLlmClient(httpClient: blockingMock);

    const ByokConfig insecureConfig = ByokConfig(
      enabled: true,
      provider: ByokProvider.openaiCompatible,
      baseUrl: 'http://insecure.example.com/v1',
      model: 'gpt-mock',
      apiKey: 'sk-test-placeholder',
    );
    expect(insecureConfig.isReadyForRemote, isFalse);

    final ByokReplyOutcome? blockedOutcome = await client.ask(
      config: insecureConfig,
      query: '练后怎么补蛋白',
      profile: starterProfile,
      ragHits: const <KnowledgeRetrievalHit>[],
      isPlanRequest: false,
      completedDays: const <int>{0, 1},
    );
    expect(blockedOutcome, isNull);
    expect(callCount, 0);

    // Localhost debug HTTP is permitted.
    final ByokReplyOutcome? localOutcome = await client.ask(
      config: const ByokConfig(
        enabled: true,
        provider: ByokProvider.openaiCompatible,
        baseUrl: 'http://127.0.0.1:11434/v1',
        model: 'local-mock',
        apiKey: 'sk-local-debug',
      ),
      query: '练后怎么补蛋白',
      profile: starterProfile,
      ragHits: const <KnowledgeRetrievalHit>[],
      isPlanRequest: false,
      completedDays: const <int>{0, 1},
    );
    expect(localOutcome, isNotNull);
    expect(callCount, 1);
  });

  test('Remote BYOK workout review injects latest workout log details and streak days into prompt', () async {
    late String capturedSystemPrompt;
    late String capturedUserPrompt;
    final MockClient reviewMock = MockClient((http.Request request) async {
      final Map<String, dynamic> body =
          jsonDecode(request.body) as Map<String, dynamic>;
      final List<dynamic> messages = body['messages'] as List<dynamic>;
      capturedSystemPrompt =
          (messages[0] as Map<String, dynamic>)['content'] as String;
      capturedUserPrompt =
          (messages[1] as Map<String, dynamic>)['content'] as String;
      return http.Response(
        jsonEncode(<String, dynamic>{
          'choices': <Map<String, dynamic>>[
            <String, dynamic>{
              'message': <String, dynamic>{
                'content': '结合你刚完成的臀腿唤醒（24 分钟、9 组），今天偏累建议明天主动恢复。',
              },
            },
          ],
        }),
        200,
        headers: <String, String>{'content-type': 'application/json'},
      );
    });

    final ShellController shell = ShellController(
      fixture: starterFixture,
      storage: MemoryKeyValueStorage(),
      usePersistedState: false,
    );
    shell.completeWorkout(
      dayIndex: 2,
      sessionTitle: '臀腿唤醒',
      durationMinutes: 24,
      completedSets: 9,
      exerciseIds: const <String>['glute-bridge', 'dead-bug'],
      records: const <String, ExerciseLastRecord>{},
      feeling: 'tired',
    );
    shell.saveByokConfig(
      const ByokConfig(
        enabled: true,
        provider: ByokProvider.openaiCompatible,
        baseUrl: 'https://mock.example.com/v1',
        model: 'gpt-review-mock',
        apiKey: 'sk-review-placeholder',
      ),
    );

    final CoachController coach = CoachController(
      shellController: shell,
      byokClient: ByokLlmClient(httpClient: reviewMock),
    );

    await coach.sendMessage('复盘刚才的训练');

    expect(coach.messages.length, 2);
    expect(coach.messages.last.sourceLabel, contains('BYOK · OpenAI 兼容'));
    expect(capturedSystemPrompt, contains('臀腿唤醒'));
    expect(capturedSystemPrompt, contains('24 分钟'));
    expect(capturedSystemPrompt, contains('9 组'));
    expect(capturedSystemPrompt, contains('偏累'));
    expect(capturedSystemPrompt, contains('臀桥'));
    expect(capturedSystemPrompt, contains('死虫式'));
    expect(capturedSystemPrompt, contains('连续打卡 13 天'));
    expect(capturedUserPrompt, contains('待复盘的最近一次训练'));
    expect(capturedUserPrompt, contains('臀腿唤醒'));

    coach.dispose();
    shell.dispose();
  });

  test('validateAndSanitizeRemoteDraft caps exercises per day at 6 and emits friendly truncation notice', () async {
    final List<String> compliantIds = CoachPlanEngine.compliantExercisesFor(
      starterProfile,
    ).map((e) => e.id).take(9).toList();
    expect(compliantIds.length, 9);

    final ValidatedDraftResult result =
        CoachPlanEngine.validateAndSanitizeRemoteDraft(
          payload: <String, dynamic>{
            'sets': 3,
            'days': <Map<String, dynamic>>[
              <String, dynamic>{
                'dayIndex': 2,
                'title': '超长远端课表',
                'exercises': compliantIds
                    .map((String id) => <String, dynamic>{'id': id, 'reps': 12})
                    .toList(),
              },
            ],
          },
          profile: starterProfile,
          completedDays: const <int>{0, 1},
          request: '排一版本周计划',
          remoteSourceLabel: 'BYOK · OpenAI 兼容',
        );

    expect(result.usedLocalFallback, isFalse);
    expect(result.replacedCount, 0);
    expect(result.truncatedCount, 3);
    expect(
      result.draft.days.first.exercises.length,
      CoachPlanEngine.maxExercisesPerDay,
    );
    expect(result.draft.sanitizedNote, isNotNull);
    expect(result.draft.sanitizedNote, contains('每日最多 6 个动作'));
    expect(result.draft.sanitizedNote, contains('精简超出动作 3 个'));

    // Verify combined replacement + truncation through ByokLlmClient.ask
    final MockClient planMock = MockClient((http.Request _) async {
      return http.Response(
        jsonEncode(<String, dynamic>{
          'choices': <Map<String, dynamic>>[
            <String, dynamic>{
              'message': <String, dynamic>{
                'content': jsonEncode(<String, dynamic>{
                  'reply': '已生成远端周计划。',
                  'sets': 3,
                  'days': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'dayIndex': 2,
                      'title': '精简测试课',
                      'exercises': <Map<String, dynamic>>[
                        ...compliantIds
                            .take(5)
                            .map(
                              (String id) => <String, dynamic>{
                                'id': id,
                                'reps': 12,
                              },
                            ),
                        <String, dynamic>{'id': 'hallucinated-001', 'reps': 12},
                        ...compliantIds
                            .skip(5)
                            .take(2)
                            .map(
                              (String id) => <String, dynamic>{
                                'id': id,
                                'reps': 12,
                              },
                            ),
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

    final ByokLlmClient client = ByokLlmClient(httpClient: planMock);
    final ByokReplyOutcome? outcome = await client.ask(
      config: const ByokConfig(
        enabled: true,
        provider: ByokProvider.openaiCompatible,
        baseUrl: 'https://mock.example.com/v1',
        model: 'gpt-plan-mock',
        apiKey: 'sk-plan-placeholder',
      ),
      query: '排一版本周计划',
      profile: starterProfile,
      ragHits: const <KnowledgeRetrievalHit>[],
      isPlanRequest: true,
      completedDays: const <int>{0, 1},
    );
    expect(outcome, isNotNull);
    expect(outcome!.draft, isNotNull);
    expect(
      outcome.draft!.days.first.exercises.length,
      CoachPlanEngine.maxExercisesPerDay,
    );
    expect(
      outcome.draft!.days.first.exercises.every(
        (DraftExerciseSlot slot) =>
            ExerciseCatalog.byId(slot.exerciseId) != null,
      ),
      isTrue,
    );
    expect(outcome.paragraphs.join('\n'), contains('已自动替换 1 个不合规动作'));
    expect(outcome.paragraphs.join('\n'), contains('精简超出动作 2 个'));
  });

  testWidgets(
    'BYOK sheet switches protocol endpoints cleanly, blocks insecure HTTP, discloses outbound data, and clears saved credentials',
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
          usePersistedState: true,
        ),
      );

      // Open Profile -> BYOK config sheet
      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();
      final Finder byokRow = find.text('AI 大模型 BYOK 配置');
      await tester.ensureVisible(byokRow);
      await tester.tap(byokRow);
      await tester.pumpAndSettle();

      // Verify outbound data disclosure & Web storage boundary
      expect(find.textContaining('身高/体重/目标/伤病限制与器材偏好'), findsOneWidget);
      expect(find.textContaining('浏览器本地存储'), findsOneWidget);

      // Fill OpenAI Base URL & model, then switch to Gemini
      final Finder textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), 'https://api.deepseek.com/v1');
      await tester.enterText(textFields.at(1), 'deepseek-chat');
      await tester.enterText(textFields.at(2), 'sk-widget-placeholder-key');
      await tester.pumpAndSettle();

      final Finder geminiTab = find.text('Gemini 原生');
      await tester.ensureVisible(geminiTab);
      await tester.pumpAndSettle();
      await tester.tap(geminiTab);
      await tester.pumpAndSettle();

      final TextField baseUrlAfterGemini = tester.widget<TextField>(
        textFields.at(0),
      );
      final TextField modelAfterGemini = tester.widget<TextField>(
        textFields.at(1),
      );
      expect(
        baseUrlAfterGemini.controller?.text,
        ByokProvider.gemini.defaultBaseUrl,
      );
      expect(
        modelAfterGemini.controller?.text,
        ByokProvider.gemini.defaultModel,
      );

      // Switch back to OpenAI -> restores previous OpenAI endpoint/model
      final Finder openAiTab = find.text('OpenAI 兼容');
      await tester.ensureVisible(openAiTab);
      await tester.pumpAndSettle();
      await tester.tap(openAiTab);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(textFields.at(0)).controller?.text,
        'https://api.deepseek.com/v1',
      );
      expect(
        tester.widget<TextField>(textFields.at(1)).controller?.text,
        'deepseek-chat',
      );

      // Try saving non-local http:// URL -> blocked with error
      await tester.enterText(
        textFields.at(0),
        'http://insecure.example.com/v1',
      );
      await tester.tap(find.text('保存并启用'));
      await tester.pumpAndSettle();
      expect(find.textContaining('禁止使用明文 http://'), findsOneWidget);
      expect(find.text('保存并启用'), findsOneWidget);

      // Save valid HTTPS URL
      await tester.enterText(textFields.at(0), 'https://api.deepseek.com/v1');
      await tester.tap(find.text('保存并启用'));
      await tester.pumpAndSettle();
      expect(find.text('BYOK · OpenAI 兼容'), findsOneWidget);

      // Switch to Coach tab -> verify remote privacy hint & mode badge
      await tester.tap(find.text('AI私教'));
      await tester.pumpAndSettle();
      expect(find.textContaining('远端 BYOK 已开启'), findsOneWidget);

      // Open BYOK sheet from Coach badge -> clear credentials
      await tester.tap(find.text('BYOK · OpenAI 兼容'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('清除已保存凭证'));
      await tester.pumpAndSettle();

      expect(find.textContaining('已彻底清除本地保存的 API Key'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).at(2)).controller?.text,
        isEmpty,
      );
      expect(storage.getJson('byok.v1.fitness-starter@1'), isNull);

      // Close sheet -> Coach page back to local fallback
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('本地兜底'), findsOneWidget);
      expect(find.textContaining('当前为本地兜底'), findsOneWidget);
    },
  );
}
